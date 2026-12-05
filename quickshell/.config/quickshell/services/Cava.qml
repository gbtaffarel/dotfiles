pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick 6.10

Singleton {
    id: root

    property int bars: 36
    property bool active: false
    property bool available: false
    property var values: Array(bars).fill(0)

    readonly property bool running: available && active

    // Check once on startup if cava is installed
    Process {
        id: checkCavaProc
        running: true
        command: ["/bin/sh", "-c", "command -v cava >/dev/null 2>&1 && echo yes || echo no"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.available = text.trim() === "yes";
            }
        }
    }

    // Only spawn cava while a consumer explicitly sets Cava.active = true
    Process {
        id: cavaProc
        running: root.running
        command: [
            "/bin/sh", "-c",
            "printf '[general]\nframerate = 60\nbars = " + root.bars + "\nautosens = 1\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 1000\n' | cava -p /dev/stdin"
        ]
        stdout: SplitParser {
            onRead: line => {
                const raw = line.trim();
                if (!raw) return;
                const parts = raw.split(";").filter(p => p.length > 0);
                if (parts.length === 0) return;
                const next = [];
                for (let i = 0; i < root.bars; i++) {
                    const v = i < parts.length ? parseInt(parts[i], 10) : 0;
                    next.push(isNaN(v) ? 0 : Math.max(0, Math.min(1, v / 1000)));
                }
                root.values = next;
            }
        }
        onRunningChanged: {
            if (!running) {
                root.values = Array(root.bars).fill(0);
            }
        }
    }
}
