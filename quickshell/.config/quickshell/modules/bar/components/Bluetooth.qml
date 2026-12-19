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
    readonly property var bt: QsServices.Bluetooth

    implicitWidth: Math.max(28, btRow.implicitWidth + 16)
    implicitHeight: barConfig.pillHeight
    radius: barConfig.pillRadius
    color: pywal.color8

    Process {
        id: bluetuiProc
        command: ["kitty", "--title=bluetui", "-e", "bluetui"]
    }

    RowLayout {
        id: btRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            id: btIcon
            text: bt.icon
            font.family: root.barConfig.iconFontFamily
            font.pixelSize: root.barConfig.iconSize
            color: bt.powered ? pywal.pillText : Qt.rgba(pywal.pillText.r, pywal.pillText.g, pywal.pillText.b, 0.55)
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            id: btCount
            visible: bt.powered && bt.connected && bt.numConnections > 0
            text: bt.numConnections.toString()
            font.family: root.barConfig.fontFamily
            font.pixelSize: root.barConfig.fontSize
            color: pywal.pillText
            Layout.alignment: Qt.AlignVCenter
        }
    }

    HoverHandler {
        id: btHover
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                bt.togglePower();
            } else {
                bluetuiProc.running = true;
            }
        }
    }

    StyledTooltip {
        barWindow: root.barWindow
        targetItem: root
        shown: btHover.hovered
        text: bt.tooltipText
    }
}
