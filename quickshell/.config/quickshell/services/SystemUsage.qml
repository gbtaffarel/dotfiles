pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Core bar monitoring (CPU, Temp, Memory via in-process FileView)
    property bool active: true
    // Detailed monitoring (Disk, Network throughput, GPU, Top processes) — only enabled when a dashboard/CC requests it
    property bool detailedMonitoring: false

    property real cpuPerc: 0
    readonly property int cpuPercentage: Math.round(cpuPerc * 100)
    property int cpuTemperature: 0
    property string tempSensorPath: ""
    readonly property string cpuTooltip: "CPU: " + cpuPercentage + "%\nTemperatura: " + cpuTemperature + "°C"

    property real memUsed: 0
    property real memTotal: 1
    readonly property real memPerc: memTotal > 0 ? memUsed / memTotal : 0
    readonly property real memUsedGb: memUsed / (1024 * 1024 * 1024)
    readonly property real memTotalGb: memTotal > 0 ? memTotal / (1024 * 1024 * 1024) : 1
    readonly property int memPercentage: Math.round(memPerc * 100)
    readonly property string memTooltip: memUsedGb.toFixed(1) + " GiB / " + memTotalGb.toFixed(1) + " GiB (" + memPercentage + "%)"

    property real diskUsed: 0
    property real diskTotal: 1
    readonly property real diskPerc: diskTotal > 0 ? diskUsed / diskTotal : 0

    // Network speed tracking (only active when detailedMonitoring === true)
    property real downloadSpeed: 0
    property real uploadSpeed: 0
    property real lastRxBytes: 0
    property real lastTxBytes: 0
    property real lastNetTime: 0
    property var networkHistory: []

    // GPU monitoring (only active when detailedMonitoring === true)
    property bool hasGpu: false
    property string gpuType: "none"
    property real gpuUsage: 0
    property real gpuTemp: 0
    property real gpuMemUsed: 0
    property real gpuMemTotal: 0
    readonly property real gpuMemPerc: gpuMemTotal > 0 ? gpuMemUsed / gpuMemTotal : 0

    // Top processes (only active when detailedMonitoring === true)
    property var topProcesses: []

    property real lastCpuIdle: 0
    property real lastCpuTotal: 0

    function formatBytes(bytes) {
        const gb = bytes / (1024 ** 3);
        if (gb >= 1) return { value: gb, unit: "GB" };
        const mb = bytes / (1024 ** 2);
        if (mb >= 1) return { value: mb, unit: "MB" };
        const kb = bytes / 1024;
        return { value: kb, unit: "KB" };
    }

    // One-shot sensor path discovery (prefers Intel coretemp, then AMD k10temp/zenpower, then thermal_zone0)
    Process {
        id: discoverTempSensor
        running: true
        command: [
            "/bin/sh", "-c",
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  n=$(cat \"$h/name\" 2>/dev/null); " +
            "  if [ \"$n\" = 'coretemp' ] || [ \"$n\" = 'k10temp' ] || [ \"$n\" = 'zenpower' ]; then " +
            "    if [ -r \"$h/temp1_input\" ]; then echo \"$h/temp1_input\"; exit 0; fi; " +
            "  fi; " +
            "done; " +
            "for t in /sys/class/thermal/thermal_zone*/temp; do " +
            "  if [ -r \"$t\" ]; then echo \"$t\"; exit 0; fi; " +
            "done"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p.length > 0) {
                    root.tempSensorPath = p;
                    tempFile.reload();
                }
            }
        }
    }

    // In-process /proc/stat reader (no /bin/sh fork)
    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            const m = text().match(/^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/);
            if (m) {
                const stats = m.slice(1).map(n => parseInt(n, 10));
                const total = stats.reduce((a, b) => a + b, 0);
                const idle = stats[3] + (stats[4] ?? 0);

                if (root.lastCpuTotal > 0) {
                    const totalDiff = total - root.lastCpuTotal;
                    const idleDiff = idle - root.lastCpuIdle;
                    if (totalDiff > 0) {
                        root.cpuPerc = Math.max(0, Math.min(1, 1 - (idleDiff / totalDiff)));
                    }
                }
                root.lastCpuTotal = total;
                root.lastCpuIdle = idle;
            }
        }
    }

    // In-process /proc/meminfo reader (no free fork)
    FileView {
        id: meminfoFile
        path: "/proc/meminfo"
        onLoaded: {
            const data = text();
            const totalMatch = data.match(/MemTotal:\s+(\d+)/);
            const availMatch = data.match(/MemAvailable:\s+(\d+)/);
            if (totalMatch && availMatch) {
                const totalBytes = parseInt(totalMatch[1], 10) * 1024;
                const availBytes = parseInt(availMatch[1], 10) * 1024;
                root.memTotal = totalBytes > 0 ? totalBytes : 1;
                root.memUsed = Math.max(0, totalBytes - availBytes);
            }
        }
    }

    // In-process hwmon temperature reader
    FileView {
        id: tempFile
        path: root.tempSensorPath
        onLoaded: {
            if (!root.tempSensorPath) return;
            const val = parseInt(text().trim(), 10);
            if (!isNaN(val) && val > 0) {
                root.cpuTemperature = val > 1000 ? Math.round(val / 1000) : val;
            }
        }
    }

    // Detailed monitoring (lazy — only triggered if detailedMonitoring is enabled)
    onDetailedMonitoringChanged: {
        if (detailedMonitoring && gpuType === "none") {
            gpuDetectProc.running = true;
        }
    }

    Process {
        id: diskProcess
        command: ["/bin/sh", "-c", "df -B1 / | tail -1"]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(/\s+/);
                if (parts.length >= 3) {
                    root.diskTotal = parseInt(parts[1], 10) || 1;
                    root.diskUsed = parseInt(parts[2], 10) || 0;
                }
            }
        }
    }

    FileView {
        id: netDevFile
        path: "/proc/net/dev"
        onLoaded: {
            const lines = text().trim().split("\n").slice(2);
            let rxBytes = 0;
            let txBytes = 0;
            for (let i = 0; i < lines.length; i++) {
                const parts = lines[i].trim().split(/[\s:]+/);
                if (parts.length >= 10 && parts[0] !== "lo") {
                    rxBytes += parseInt(parts[1], 10) || 0;
                    txBytes += parseInt(parts[9], 10) || 0;
                }
            }
            const now = Date.now() / 1000;
            if (root.lastNetTime > 0) {
                const dt = now - root.lastNetTime;
                if (dt > 0) {
                    root.downloadSpeed = Math.max(0, (rxBytes - root.lastRxBytes) / dt);
                    root.uploadSpeed = Math.max(0, (txBytes - root.lastTxBytes) / dt);
                    root.networkHistory.push({ download: root.downloadSpeed, upload: root.uploadSpeed });
                    if (root.networkHistory.length > 30) root.networkHistory.shift();
                    root.networkHistoryChanged();
                }
            }
            root.lastRxBytes = rxBytes;
            root.lastTxBytes = txBytes;
            root.lastNetTime = now;
        }
    }

    Process {
        id: gpuDetectProc
        command: ["/bin/sh", "-c", "if command -v nvidia-smi >/dev/null 2>&1; then echo 'nvidia'; elif command -v radeontop >/dev/null 2>&1; then echo 'amd'; elif [ -d /sys/class/drm/card0/device/drm/card0 ]; then echo 'intel'; else echo 'none'; fi"]
        stdout: SplitParser {
            onRead: data => {
                root.gpuType = data.trim();
                root.hasGpu = root.gpuType !== "none";
            }
        }
    }

    Process {
        id: nvidiaGpuProc
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits"]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(",").map(x => x.trim());
                if (parts.length >= 4) {
                    root.gpuUsage = parseFloat(parts[0]) || 0;
                    root.gpuTemp = parseFloat(parts[1]) || 0;
                    root.gpuMemUsed = parseFloat(parts[2]) || 0;
                    root.gpuMemTotal = parseFloat(parts[3]) || 0;
                }
            }
        }
    }

    Process {
        id: topProcessesProc
        command: ["/bin/sh", "-c", "ps aux --sort=-%cpu | head -6 | tail -5 | awk '{print $11\"|\"$3\"|\"$2}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").filter(l => l.length > 0);
                root.topProcesses = lines.map(line => {
                    const parts = line.split("|");
                    return {
                        name: parts[0] || "Unknown",
                        cpu: parseFloat(parts[1]) || 0,
                        pid: parseInt(parts[2], 10) || 0
                    };
                });
            }
        }
    }

    Timer {
        id: updateTimer
        interval: 2500
        repeat: true
        running: root.active
        triggeredOnStart: true

        property int tickCount: 0

        onTriggered: {
            tickCount++;
            statFile.reload();
            meminfoFile.reload();
            if (root.tempSensorPath) {
                tempFile.reload();
            }

            if (root.detailedMonitoring) {
                netDevFile.reload();
                if (tickCount % 4 === 0) diskProcess.running = true;
                if (tickCount % 2 === 0 && root.hasGpu && root.gpuType === "nvidia") nvidiaGpuProc.running = true;
                if (tickCount % 3 === 0) topProcessesProc.running = true;
            }
        }
    }
}
