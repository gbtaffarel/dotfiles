import QtQuick 6.10
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../../../config" as QsConfig
import "../../../services" as QsServices

Item {
    id: root

    property var barWindow: null
    property bool suppressTooltip: false
    property bool calendarOpen: false

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property var time: QsServices.Time

    implicitWidth: clockText.implicitWidth + 12
    implicitHeight: barConfig.pillHeight

    Process {
        id: openCalendarProc
        command: ["zen-browser", "https://calendar.google.com"]
    }

    Text {
        id: clockText
        anchors.centerIn: parent
        text: time.format("hh:mm")
        font.family: root.barConfig.fontFamily
        font.pixelSize: root.barConfig.fontSize
        color: (clockHover.hovered || root.calendarOpen) ? pywal.accent : pywal.foreground

        Behavior on color {
            ColorAnimation { duration: 150 }
        }
    }

    // HoverHandler stays reliable even when overlays/popups open underneath the cursor
    HoverHandler {
        id: clockHover
    }

    MouseArea {
        id: clockMouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                root.calendarOpen = false;
                openCalendarProc.running = true;
            } else if (mouse.button === Qt.RightButton && root.barConfig.clock.enableCalendarOnRightClick) {
                root.calendarOpen = !root.calendarOpen;
            }
        }
    }

    // Hover date tooltip via PopupWindow
    StyledTooltip {
        barWindow: root.barWindow
        targetItem: root
        shown: clockHover.hovered && !root.calendarOpen && !root.suppressTooltip
        text: {
            const raw = time.formatLocalized("dddd, d 'de' MMMM 'de' yyyy", Qt.locale("pt_BR"));
            return raw ? (raw.charAt(0).toUpperCase() + raw.slice(1)) : "";
        }
    }

    // Right-click interactive calendar popup
    PopupWindow {
        id: calendarPopup
        visible: root.calendarOpen && root.barWindow !== null && root.barWindow !== undefined

        anchor {
            window: root.QsWindow.window ?? root.barWindow
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            adjustment: PopupAdjustment.All
            onAnchoring: {
                const win = root.QsWindow.window ?? root.barWindow;
                const content = root.QsWindow.contentItem ?? (win ? win.contentItem : null);
                if (!content) return;
                const pos = content.mapFromItem(
                    root,
                    root.width / 2 - calendarPopup.implicitWidth / 2,
                    root.height + 6
                );
                const maxX = Math.max(8, content.width - calendarPopup.implicitWidth - 8);
                anchor.rect.x = Math.round(Math.max(8, Math.min(maxX, pos.x)));
                anchor.rect.y = Math.round(pos.y);
                anchor.rect.width = 1;
                anchor.rect.height = 1;
            }
        }

        color: "transparent"
        implicitWidth: calendarView.implicitWidth
        implicitHeight: calendarView.implicitHeight

        onVisibleChanged: {
            if (!visible) {
                root.calendarOpen = false;
                calendarView.monthOffset = 0;
            }
        }

        HyprlandFocusGrab {
            active: calendarPopup.visible
            windows: root.barWindow ? [root.barWindow, calendarPopup] : [calendarPopup]
            onCleared: root.calendarOpen = false
        }

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.calendarOpen = false

            ClockCalendar {
                id: calendarView
                anchors.fill: parent
            }
        }
    }
}
