import QtQuick 6.10
import Quickshell
import "../../../config" as QsConfig
import "../../../services" as QsServices

PopupWindow {
    id: root

    property var barWindow: null
    property var targetItem: null
    property string text: ""
    property bool shown: false
    property int delay: 160

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal

    property bool delayedVisible: false

    onShownChanged: {
        if (shown) {
            showTimer.restart();
        } else {
            showTimer.stop();
            delayedVisible = false;
        }
    }

    Timer {
        id: showTimer
        interval: root.delay
        repeat: false
        onTriggered: {
            if (root.shown) {
                root.delayedVisible = true;
            }
        }
    }

    visible: delayedVisible && targetItem !== null && targetItem !== undefined && (targetItem.QsWindow.window !== null || barWindow !== null) && text.length > 0

    anchor {
        window: root.targetItem ? (root.targetItem.QsWindow.window ?? root.barWindow) : root.barWindow
        edges: Edges.Top | Edges.Left
        gravity: Edges.Bottom | Edges.Right
        adjustment: PopupAdjustment.All
        onAnchoring: {
            if (!root.targetItem) return;
            const win = root.targetItem.QsWindow.window ?? root.barWindow;
            const content = root.targetItem.QsWindow.contentItem ?? (win ? win.contentItem : null);
            if (!content) return;
            const pos = content.mapFromItem(
                root.targetItem,
                root.targetItem.width / 2 - root.implicitWidth / 2,
                root.targetItem.height + 6
            );
            const maxX = Math.max(8, content.width - root.implicitWidth - 8);
            anchor.rect.x = Math.round(Math.max(8, Math.min(maxX, pos.x)));
            anchor.rect.y = Math.round(pos.y);
            anchor.rect.width = 1;
            anchor.rect.height = 1;
        }
    }

    color: "transparent"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Rectangle {
        id: card
        implicitWidth: label.implicitWidth + 20
        implicitHeight: label.implicitHeight + 12
        width: implicitWidth
        height: implicitHeight
        radius: 6
        color: pywal.surfaceElevated
        border.width: 1
        border.color: pywal.borderSubtle

        Text {
            id: label
            anchors.centerIn: parent
            text: root.text
            font.family: root.barConfig.fontFamily
            font.pixelSize: 13
            color: pywal.foreground
            wrapMode: Text.NoWrap
        }
    }
}
