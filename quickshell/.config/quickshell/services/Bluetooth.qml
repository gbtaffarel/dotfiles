pragma Singleton

import Quickshell
import Quickshell.Bluetooth
import QtQuick 6.10

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter?.enabled ?? false
    readonly property string controllerAlias: adapter?.name || "Bluetooth"
    readonly property string controllerAddress: adapter?.adapterId ?? ""

    readonly property var connectedDevices: {
        if (!powered) return [];
        const list = Bluetooth.devices?.values ?? [];
        const devs = [];
        for (let i = 0; i < list.length; i++) {
            const d = list[i];
            if (d && d.connected) {
                devs.push({
                    alias: d.name || d.deviceName || d.address || "Dispositivo",
                    address: d.address ?? "",
                    batteryAvailable: d.batteryAvailable ?? false,
                    battery: d.batteryAvailable ? Math.round((d.battery ?? 0) * 100) : -1
                });
            }
        }
        return devs;
    }

    readonly property int numConnections: connectedDevices.length
    readonly property bool connected: numConnections > 0

    readonly property string icon: {
        if (!powered) return "󰂲";
        return "";
    }

    readonly property string displayText: {
        if (!powered) return "󰂲";
        if (connected && numConnections > 0) {
            return " " + numConnections;
        }
        return "";
    }

    readonly property string tooltipText: {
        if (!powered) {
            return controllerAlias + "\nBluetooth desligado (clique direito para ligar)";
        }
        let text = controllerAlias;
        if (connected && connectedDevices.length > 0) {
            text += "\n";
            for (let i = 0; i < connectedDevices.length; i++) {
                const dev = connectedDevices[i];
                const batStr = dev.batteryAvailable && dev.battery >= 0 ? ` (${dev.battery}%)` : "";
                text += "\n• " + dev.alias + batStr;
            }
        } else {
            text += "\nNenhum dispositivo conectado";
        }
        return text;
    }

    function togglePower(): void {
        if (adapter) {
            adapter.enabled = !adapter.enabled;
        }
    }
}
