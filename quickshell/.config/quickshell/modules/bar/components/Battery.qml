import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import Quickshell.Services.UPower
import "../../../config" as QsConfig
import "../../../services" as QsServices

Rectangle {
    id: root

    property var barWindow: null

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property var battery: UPower.displayDevice

    readonly property int capacity: {
        if (!battery) return 100;
        const pct = battery.percentage;
        return Math.round(pct > 1 ? pct : pct * 100);
    }

    readonly property bool isCharging: {
        if (!battery) return false;
        return battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged;
    }

    readonly property bool isCritical: !isCharging && capacity <= barConfig.alerts.batteryCritical
    readonly property bool isLow: !isCharging && capacity <= barConfig.alerts.batteryLow

    readonly property color contentColor: {
        if (isCritical) return pywal.critical;
        if (isLow) return pywal.warning;
        return pywal.pillText;
    }

    readonly property var defaultIcons: ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
    readonly property var chargingIcons: ["󰢟", "󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"]

    readonly property string icon: {
        const idx = Math.min(10, Math.max(0, Math.floor(capacity / 10)));
        return isCharging ? chargingIcons[idx] : defaultIcons[idx];
    }

    implicitWidth: batRow.implicitWidth + 16
    implicitHeight: barConfig.pillHeight
    radius: barConfig.pillRadius
    color: pywal.color8

    RowLayout {
        id: batRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            id: batText
            text: root.capacity + "%"
            font.family: root.barConfig.fontFamily
            font.pixelSize: root.barConfig.fontSize
            color: root.contentColor
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            id: batIcon
            text: root.icon
            font.family: root.barConfig.iconFontFamily
            font.pixelSize: root.barConfig.iconSize
            color: root.contentColor
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
    }

    StyledTooltip {
        barWindow: root.barWindow
        targetItem: root
        shown: mouseArea.containsMouse
        text: root.capacity + "% — " + (root.isCharging ? "Carregando" : "Na bateria")
    }
}
