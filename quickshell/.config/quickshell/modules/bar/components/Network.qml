import QtQuick 6.10
import Quickshell
import Quickshell.Io
import "../../../config" as QsConfig
import "../../../services" as QsServices

Rectangle {
    id: root

    property var barWindow: null

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property var net: QsServices.Network

    implicitWidth: Math.max(28, netText.implicitWidth + 16)
    implicitHeight: barConfig.pillHeight
    radius: barConfig.pillRadius
    color: pywal.color8

    Process {
        id: nmrsProc
        command: ["nmrs"]
    }

    Text {
        id: netText
        anchors.centerIn: parent
        text: net.icon
        font.family: root.barConfig.iconFontFamily
        font.pixelSize: root.barConfig.iconSize
        color: pywal.pillText
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: nmrsProc.running = true
    }

    StyledTooltip {
        barWindow: root.barWindow
        targetItem: root
        shown: mouseArea.containsMouse
        text: net.tooltipText
    }
}
