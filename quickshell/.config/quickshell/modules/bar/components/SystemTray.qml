import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../../../config" as QsConfig
import "../../../services" as QsServices

Rectangle {
    id: root

    property var barWindow: null
    property var activeOpenItem: null

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property bool hasItems: SystemTray.items.values.length > 0

    implicitWidth: rowLayout.implicitWidth + 16
    implicitHeight: barConfig.pillHeight
    radius: barConfig.pillRadius
    color: pywal.color8
    visible: hasItems

    RowLayout {
        id: rowLayout
        anchors.centerIn: parent
        spacing: 8

        Repeater {
            model: SystemTray.items.values

            delegate: Item {
                id: trayItem
                required property var modelData

                property bool isMenuOpen: false
                property bool suppressTooltip: false
                property var menuStack: []
                readonly property var currentMenuHandle: menuStack.length > 0 ? menuStack[menuStack.length - 1].handle : (modelData.hasMenu ? modelData.menu : null)
                readonly property string currentMenuTitle: menuStack.length > 0 ? menuStack[menuStack.length - 1].title : (modelData.title || modelData.id || "Menu")

                implicitWidth: root.barConfig.iconSize
                implicitHeight: root.barConfig.iconSize
                width: root.barConfig.iconSize
                height: root.barConfig.iconSize
                Layout.preferredWidth: root.barConfig.iconSize
                Layout.preferredHeight: root.barConfig.iconSize

                Timer {
                    id: closeMenuTimer
                    interval: 80
                    repeat: false
                    onTriggered: {
                        trayItem.isMenuOpen = false;
                    }
                }

                onIsMenuOpenChanged: {
                    if (isMenuOpen) {
                        closeMenuTimer.stop();
                        suppressTooltip = true;
                        menuStack = [];
                        if (root.activeOpenItem && root.activeOpenItem !== trayItem) {
                            root.activeOpenItem.isMenuOpen = false;
                        }
                        root.activeOpenItem = trayItem;
                        if (menuOpener.menu && typeof menuOpener.menu.opened === "function") {
                            menuOpener.menu.opened();
                        }
                    } else {
                        closeMenuTimer.stop();
                        suppressTooltip = true;
                        const closingMenu = menuOpener.menu;
                        menuStack = [];
                        if (root.activeOpenItem === trayItem) {
                            root.activeOpenItem = null;
                        }
                        if (closingMenu && typeof closingMenu.closed === "function") {
                            Qt.callLater(() => {
                                if (!trayItem.isMenuOpen) {
                                    closingMenu.closed();
                                }
                            });
                        }
                    }
                }

                IconImage {
                    anchors.fill: parent
                    source: trayItem.modelData.icon || ""
                }

                // DBus Menu Opener (dynamically switches when navigating submenus)
                QsMenuOpener {
                    id: menuOpener
                    menu: trayItem.currentMenuHandle
                }

                MouseArea {
                    id: iconMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    hoverEnabled: true

                    onEntered: {
                        if (!trayItem.isMenuOpen && !root.activeOpenItem) {
                            trayItem.suppressTooltip = false;
                        }
                    }

                    onExited: {
                        trayItem.suppressTooltip = false;
                    }

                    onClicked: mouse => {
                        trayItem.suppressTooltip = true;
                        if (mouse.button === Qt.LeftButton) {
                            if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                                trayItem.isMenuOpen = !trayItem.isMenuOpen;
                            } else {
                                trayItem.isMenuOpen = false;
                                trayItem.modelData.activate();
                            }
                        } else if (mouse.button === Qt.RightButton) {
                            if (trayItem.modelData.hasMenu) {
                                trayItem.isMenuOpen = !trayItem.isMenuOpen;
                            } else {
                                trayItem.modelData.secondaryActivate();
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            trayItem.isMenuOpen = false;
                            trayItem.modelData.secondaryActivate();
                        }
                    }

                    onWheel: wheel => {
                        trayItem.modelData.scroll(wheel.angleDelta.y, false);
                    }
                }

                // Hover tooltip for tray icon
                StyledTooltip {
                    barWindow: root.barWindow
                    targetItem: trayItem
                    shown: iconMouse.containsMouse && !trayItem.isMenuOpen && !root.activeOpenItem && !trayItem.suppressTooltip
                    text: trayItem.modelData.tooltipTitle || trayItem.modelData.title || trayItem.modelData.id || ""
                }

                // Custom Pywal Dropdown Menu Window (LayerShell overlay for reliable hover/click on Hyprland)
                PanelWindow {
                    id: menuPopup

                    property real menuX: 8
                    property real menuY: 40

                    function updatePosition(): void {
                        const win = trayItem.QsWindow.window ?? root.barWindow;
                        const content = trayItem.QsWindow.contentItem ?? (win ? win.contentItem : null);
                        if (!content) return;
                        const pos = content.mapFromItem(
                            trayItem,
                            trayItem.width / 2 - menuCard.implicitWidth / 2,
                            trayItem.height + 8
                        );
                        const screenW = menuPopup.width > 0 ? menuPopup.width : content.width;
                        const maxX = Math.max(8, screenW - menuCard.implicitWidth - 8);
                        menuPopup.menuX = Math.round(Math.max(8, Math.min(maxX, pos.x)));
                        menuPopup.menuY = Math.round(pos.y);
                    }

                    screen: root.barWindow ? root.barWindow.screen : Quickshell.screens[0]
                    visible: trayItem.isMenuOpen && root.barWindow !== null && root.barWindow !== undefined && menuOpener.children && menuOpener.children.values.length > 0

                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.namespace: "quickshell-tray-menu"
                    WlrLayershell.exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }

                    color: "transparent"

                    onVisibleChanged: {
                        if (visible) {
                            updatePosition();
                            menuFocusScope.forceActiveFocus();
                        }
                    }

                    // Backdrop captures clicks outside the menu to dismiss it
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: trayItem.isMenuOpen = false
                    }

                    FocusScope {
                        id: menuFocusScope
                        x: menuPopup.menuX
                        y: menuPopup.menuY
                        width: menuCard.implicitWidth
                        height: menuCard.implicitHeight
                        focus: true

                        Keys.onEscapePressed: {
                            if (trayItem.menuStack.length > 0) {
                                trayItem.menuStack = trayItem.menuStack.slice(0, -1);
                            } else {
                                trayItem.isMenuOpen = false;
                            }
                        }

                        Rectangle {
                            id: menuCard
                            implicitWidth: Math.max(210, Math.min(320, menuCol.implicitWidth + 24))
                            implicitHeight: menuCol.implicitHeight + 16
                            width: implicitWidth
                            height: implicitHeight
                            radius: 10
                            color: pywal.surfaceElevated
                            border.width: 1
                            border.color: pywal.borderSubtle

                            onImplicitWidthChanged: {
                                if (menuPopup.visible) menuPopup.updatePosition();
                            }

                            // Consume clicks on the card background so they don't hit the backdrop
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            }

                            ColumnLayout {
                                id: menuCol
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 3

                                // App title / Submenu back header
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.bottomMargin: 4
                                    spacing: 6

                                    Rectangle {
                                        visible: trayItem.menuStack.length > 0
                                        implicitWidth: 22
                                        implicitHeight: 22
                                        radius: 5
                                        color: backMouse.containsMouse ? pywal.color1 : pywal.surfaceVariant

                                        Text {
                                            anchors.centerIn: parent
                                            text: "‹"
                                            font.family: root.barConfig.fontFamily
                                            font.pixelSize: 15
                                            font.bold: true
                                            color: backMouse.containsMouse ? pywal.primaryText : pywal.foreground
                                        }

                                        MouseArea {
                                            id: backMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: trayItem.menuStack = trayItem.menuStack.slice(0, -1)
                                        }
                                    }

                                    IconImage {
                                        visible: trayItem.menuStack.length === 0
                                        implicitWidth: 14
                                        implicitHeight: 14
                                        source: trayItem.modelData.icon || ""
                                    }

                                    Text {
                                        text: trayItem.currentMenuTitle
                                        font.family: root.barConfig.fontFamily
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: pywal.accent
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                // Header divider
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 1
                                    color: pywal.borderSubtle
                                    Layout.bottomMargin: 2
                                }

                                // Menu entries
                                Repeater {
                                    model: menuOpener.children ? menuOpener.children.values : []

                                    delegate: Item {
                                        id: entryItem
                                        required property var modelData

                                        readonly property bool isSep: modelData?.isSeparator ?? false
                                        readonly property string rawText: modelData?.text ?? ""
                                        readonly property string cleanText: rawText.replace(/&/g, "")
                                        readonly property bool isEnabled: modelData?.enabled ?? true
                                        readonly property bool hasSubmenu: modelData?.hasChildren ?? false

                                        Layout.fillWidth: true
                                        implicitHeight: isSep ? 7 : 26

                                        // Separator line
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: parent.width
                                            height: 1
                                            color: pywal.borderSubtle
                                            visible: entryItem.isSep
                                        }

                                        // Regular item button
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 6
                                            visible: !entryItem.isSep
                                            color: itemMouse.containsMouse && entryItem.isEnabled ? pywal.color1 : "transparent"

                                            Behavior on color {
                                                ColorAnimation { duration: 120 }
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 8
                                                spacing: 8

                                                // Checkbox / radio indicator
                                                Text {
                                                    visible: entryItem.modelData?.buttonType !== undefined && entryItem.modelData?.buttonType !== 0
                                                    text: entryItem.modelData?.checkState === Qt.Checked ? "✓" : " "
                                                    font.family: root.barConfig.fontFamily
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                    color: itemMouse.containsMouse ? pywal.primaryText : pywal.accent
                                                    Layout.preferredWidth: 12
                                                }

                                                // Icon if available
                                                IconImage {
                                                    implicitWidth: 14
                                                    implicitHeight: 14
                                                    source: entryItem.modelData?.icon || ""
                                                    visible: (entryItem.modelData?.icon ?? "") !== ""
                                                }

                                                // Action text label
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: entryItem.cleanText
                                                    font.family: root.barConfig.fontFamily
                                                    font.pixelSize: 13
                                                    font.bold: itemMouse.containsMouse
                                                    color: itemMouse.containsMouse && entryItem.isEnabled ? pywal.primaryText : (entryItem.isEnabled ? pywal.foreground : Qt.rgba(pywal.foreground.r, pywal.foreground.g, pywal.foreground.b, 0.35))
                                                    elide: Text.ElideRight
                                                }

                                                // Submenu chevron
                                                Text {
                                                    visible: entryItem.hasSubmenu
                                                    text: "›"
                                                    font.family: root.barConfig.fontFamily
                                                    font.pixelSize: 14
                                                    font.bold: true
                                                    color: itemMouse.containsMouse && entryItem.isEnabled ? pywal.primaryText : pywal.mutedText
                                                }
                                            }

                                            MouseArea {
                                                id: itemMouse
                                                anchors.fill: parent
                                                hoverEnabled: entryItem.isEnabled
                                                cursorShape: entryItem.isEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                                                onClicked: {
                                                    const entry = entryItem.modelData;
                                                    if (!entryItem.isEnabled || !entry) return;
                                                    if (entryItem.hasSubmenu) {
                                                        const nextStack = trayItem.menuStack.slice();
                                                        nextStack.push({
                                                            handle: entry,
                                                            title: entryItem.cleanText || "Submenu"
                                                        });
                                                        trayItem.menuStack = nextStack;
                                                        return;
                                                    }
                                                    if (typeof entry.triggered === "function") {
                                                        entry.triggered();
                                                    } else if (typeof entry.sendTriggered === "function") {
                                                        entry.sendTriggered();
                                                    }
                                                    closeMenuTimer.restart();
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
