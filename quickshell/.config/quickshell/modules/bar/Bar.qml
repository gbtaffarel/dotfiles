import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "components" as BarComponents
import "../../config" as QsConfig
import "../../services" as QsServices

Item {
    id: root

    property var screen
    property var barWindow

    property bool mediaCenterOpen: false

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal

    readonly property bool keepMediaCenterOpen: topEdgeHover.hovered || bridgeHover.hovered || mediaCenterPopup.isHovered || mediaCenterPopup.isSeeking

    onKeepMediaCenterOpenChanged: {
        if (keepMediaCenterOpen) {
            mediaCloseTimer.stop();
        } else if (mediaCenterOpen) {
            mediaCloseTimer.restart();
        }
    }

    // Small debounce so brushing the top edge opens smoothly without accidental flicker
    Timer {
        id: mediaOpenTimer
        interval: 60
        repeat: false
        onTriggered: {
            if (topEdgeHover.hovered && !centerSection.calendarOpen) {
                root.mediaCenterOpen = true;
            }
        }
    }

    // Short grace period when leaving both the top bridge and the media center panel
    Timer {
        id: mediaCloseTimer
        interval: 200
        repeat: false
        onTriggered: {
            if (!root.keepMediaCenterOpen) {
                root.mediaCenterOpen = false;
            }
        }
    }

    // Bar Background
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(pywal.background.r, pywal.background.g, pywal.background.b, barConfig.backgroundOpacity)
    }

    // ═══════════════════════════════════════════════════════════════
    // TOP-EDGE HOVER TRIGGER FOR CAELESTIA-STYLE MEDIA CENTER
    // ═══════════════════════════════════════════════════════════════
    // 1. Trigger strip along the very top edge of the screen (centered above Clock)
    Item {
        id: topEdgeTrigger
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: 420
        height: 6
        z: 50

        HoverHandler {
            id: topEdgeHover
            onHoveredChanged: {
                if (hovered) {
                    mediaCloseTimer.stop();
                    if (!root.mediaCenterOpen && !centerSection.calendarOpen) {
                        mediaOpenTimer.restart();
                    }
                } else {
                    mediaOpenTimer.stop();
                    if (root.mediaCenterOpen && !root.keepMediaCenterOpen) {
                        mediaCloseTimer.restart();
                    }
                }
            }
        }
    }

    // 2. Seamless hover bridge from the top edge through the bar down into the Media Center
    Item {
        id: topBridgeZone
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(360, mediaCenterPopup.implicitWidth)
        z: 49

        HoverHandler {
            id: bridgeHover
        }
    }

    // ═══════════════════════════════════════════════════════════════
    // LEFT MODULES - Workspaces
    // ═══════════════════════════════════════════════════════════════
    Row {
        id: leftSection
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        BarComponents.Workspaces {
            id: workspacesModule
            screen: root.screen
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // ═══════════════════════════════════════════════════════════════
    // CENTER MODULE - Clock with Date Tooltip & Calendar Popup
    // ═══════════════════════════════════════════════════════════════
    BarComponents.Clock {
        id: centerSection
        barWindow: root.barWindow
        suppressTooltip: root.mediaCenterOpen
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        onCalendarOpenChanged: {
            if (calendarOpen) {
                root.mediaCenterOpen = false;
            }
        }
    }

    // ═══════════════════════════════════════════════════════════════
    // RIGHT MODULES - Tray, Submap, Volume, Battery, Bluetooth, Network, CPU, Memory
    // ═══════════════════════════════════════════════════════════════
    Row {
        id: rightSection
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.barConfig.sectionSpacing

        // 1. System Tray
        BarComponents.SystemTray {
            barWindow: root.barWindow
            anchors.verticalCenter: parent.verticalCenter
        }

        // 2. Hyprland Submap (e.g. resize)
        BarComponents.Submap {
            anchors.verticalCenter: parent.verticalCenter
        }

        // 3. Volume + Slider
        BarComponents.Volume {
            barWindow: root.barWindow
            anchors.verticalCenter: parent.verticalCenter
        }

        // 4. Battery
        BarComponents.Battery {
            barWindow: root.barWindow
            anchors.verticalCenter: parent.verticalCenter
        }

        // 5. Bluetooth
        BarComponents.Bluetooth {
            barWindow: root.barWindow
            anchors.verticalCenter: parent.verticalCenter
        }

        // 6. Network
        BarComponents.Network {
            barWindow: root.barWindow
            anchors.verticalCenter: parent.verticalCenter
        }

        // 7. CPU & Temperature
        BarComponents.CpuTemp {
            barWindow: root.barWindow
            anchors.verticalCenter: parent.verticalCenter
        }

        // 8. Memory
        BarComponents.Memory {
            barWindow: root.barWindow
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Caelestia-style Multimedia Center (centered below Clock on top-edge hover)
    BarComponents.MediaCenterPopup {
        id: mediaCenterPopup
        screen: root.screen
        barWindow: root.barWindow
        open: root.mediaCenterOpen
        onRequestClose: root.mediaCenterOpen = false
    }
}
