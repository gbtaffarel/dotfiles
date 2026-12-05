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

    readonly property bool isCritical: sys.cpuTemperature >= barConfig.alerts.cpuTempCritical
    readonly property bool isWarning: sys.cpuTemperature >= barConfig.alerts.cpuTempWarning
    readonly property color tempColor: {
        if (isCritical) return pywal.critical;
        if (isWarning) return pywal.warning;
        return pywal.pillText;
    }

    implicitWidth: cpuRow.implicitWidth + 16
    implicitHeight: barConfig.pillHeight
    radius: barConfig.pillRadius
    color: pywal.color8

    Process {
        id: btopProc
        command: ["kitty", "--title=btop", "-e", "btop"]
    }

    RowLayout {
        id: cpuRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            id: cpuIcon
            text: ""
            font.family: root.barConfig.iconFontFamily
            font.pixelSize: root.barConfig.iconSize
            color: root.tempColor
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            id: cpuText
            text: sys.cpuPercentage + "% | " + sys.cpuTemperature + "°C"
            font.family: root.barConfig.fontFamily
            font.pixelSize: root.barConfig.fontSize
            color: root.tempColor
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: btopProc.running = true
    }

    StyledTooltip {
        barWindow: root.barWindow
        targetItem: root
        shown: mouseArea.containsMouse
        text: sys.cpuTooltip
    }
}
