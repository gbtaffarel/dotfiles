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
    readonly property var audio: QsServices.Audio
    readonly property bool isBoosted: !audio.muted && audio.percentage > 100

    implicitWidth: rowLayout.implicitWidth + 16
    implicitHeight: barConfig.pillHeight
    radius: barConfig.pillRadius
    color: pywal.color8

    Process {
        id: pavuProc
        command: ["pavucontrol"]
    }

    // Wheel scroll adjusts volume, acceptedButtons: Qt.NoButton ensures click pass-through
    MouseArea {
        anchors.fill: parent
        hoverEnabled: false
        acceptedButtons: Qt.NoButton

        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                audio.increaseVolume();
            } else if (wheel.angleDelta.y < 0) {
                audio.decreaseVolume();
            }
        }
    }

    RowLayout {
        id: rowLayout
        anchors.centerIn: parent
        spacing: 8

        // Volume label & icon
        Item {
            id: labelArea
            implicitWidth: volRow.implicitWidth
            implicitHeight: 24

            RowLayout {
                id: volRow
                anchors.centerIn: parent
                spacing: 5

                Text {
                    id: volText
                    visible: !audio.muted
                    text: audio.percentage + "%"
                    font.family: root.barConfig.fontFamily
                    font.pixelSize: root.barConfig.fontSize
                    color: root.isBoosted ? pywal.warning : pywal.pillText
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    id: volIcon
                    text: audio.icon
                    font.family: root.barConfig.iconFontFamily
                    font.pixelSize: root.barConfig.iconSize
                    color: audio.muted ? Qt.rgba(pywal.pillText.r, pywal.pillText.g, pywal.pillText.b, 0.55) : (root.isBoosted ? pywal.warning : pywal.pillText)
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            MouseArea {
                id: labelMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton

                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton) {
                        pavuProc.running = true;
                    } else if (mouse.button === Qt.MiddleButton) {
                        audio.toggleMute();
                    }
                }
            }
        }

        // PulseAudio / PipeWire Slider
        Item {
            id: sliderContainer
            implicitWidth: 75
            implicitHeight: 16

            Rectangle {
                id: trough
                anchors.verticalCenter: parent.verticalCenter
                width: 75
                height: 8
                radius: 5
                color: audio.muted ? Qt.rgba(pywal.background.r, pywal.background.g, pywal.background.b, 0.45) : pywal.color2
                opacity: audio.muted ? 0.55 : 1.0

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: audio.muted ? 0 : Math.min(parent.width, Math.max(4, Math.min(1.0, audio.volume) * parent.width))
                    radius: 5
                    color: root.isBoosted ? pywal.warning : pywal.color1

                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }

            MouseArea {
                id: sliderMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true

                function updateFromMouse(mouseX) {
                    const norm = Math.max(0, Math.min(1.0, mouseX / trough.width));
                    audio.setVolume(norm);
                }

                onPressed: mouse => updateFromMouse(mouse.x)
                onPositionChanged: mouse => {
                    if (pressed) {
                        updateFromMouse(mouse.x);
                    }
                }
            }
        }
    }

    StyledTooltip {
        barWindow: root.barWindow
        targetItem: root
        shown: labelMouse.containsMouse || sliderMouse.containsMouse
        text: audio.muted ? "Áudio mudo (botão do meio desmuta)" : ("Volume: " + audio.percentage + "%")
    }
}
