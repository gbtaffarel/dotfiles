import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import Quickshell.Io
import "../../../config" as QsConfig
import "../../../services" as QsServices

Rectangle {
    id: root

    property var barWindow: null

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property var sys: QsServices.SystemUsage

    implicitWidth: memRow.implicitWidth + 16
    implicitHeight: barConfig.pillHeight
    radius: barConfig.pillRadius
    color: pywal.color8

    Process {
        id: htopProc
        command: ["kitty", "--title=htop", "-e", "htop"]
    }

    RowLayout {
        id: memRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            id: memIcon
            text: ""
            font.family: root.barConfig.iconFontFamily
            font.pixelSize: root.barConfig.iconSize
            color: pywal.pillText
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            id: memText
            text: sys.memPercentage + "%"
            font.family: root.barConfig.fontFamily
            font.pixelSize: root.barConfig.fontSize
            color: pywal.pillText
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: htopProc.running = true
    }

    StyledTooltip {
        barWindow: root.barWindow
        targetItem: root
        shown: mouseArea.containsMouse
        text: sys.memTooltip
    }
}
