import Quickshell
import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../../config" as QsConfig
import "../../../services" as QsServices

Item {
    id: root

    property var screen

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property var hypr: QsServices.Hypr

    // Determine active workspace on this monitor
    readonly property var currentMonitor: hypr.monitorFor(screen)
    readonly property int activeWsId: currentMonitor?.activeWorkspace?.id ?? hypr.activeWsId

    // Persistent 1..N plus any higher existing/active workspace
    readonly property var workspaceList: {
        const count = barConfig.workspaces.persistentCount;
        const list = [];
        for (let i = 1; i <= count; i++) list.push(i);
        const allWs = hypr.workspaces?.values ?? [];
        for (let i = 0; i < allWs.length; i++) {
            const id = allWs[i].id;
            if (id > count && !list.includes(id)) {
                list.push(id);
            }
        }
        if (activeWsId > count && !list.includes(activeWsId)) {
            list.push(activeWsId);
        }
        list.sort((a, b) => a - b);
        return list;
    }

    implicitWidth: rowLayout.implicitWidth
    implicitHeight: barConfig.pillHeight

    // Wheel mouse area with acceptedButtons: Qt.NoButton so clicks pass through
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: false
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                hypr.scrollWorkspace(1);
            } else if (wheel.angleDelta.y < 0) {
                hypr.scrollWorkspace(-1);
            }
        }
    }

    RowLayout {
        id: rowLayout
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: root.workspaceList

            delegate: Rectangle {
                id: wsButton

                required property int modelData
                required property int index

                readonly property int wsId: modelData
                readonly property var wsObj: (hypr.workspaces?.values ?? []).find(w => w.id === wsId) ?? null
                readonly property bool isActive: root.activeWsId === wsId
                readonly property bool isUrgent: wsObj?.urgent ?? false
                readonly property bool isOccupied: (wsObj?.lastIpcObject?.windows ?? 0) > 0
                readonly property bool isOtherMonitor: {
                    if (!wsObj || !wsObj.monitor || !root.currentMonitor) return false;
                    return wsObj.monitor.name !== root.currentMonitor.name;
                }

                implicitWidth: Math.max(26, wsText.implicitWidth + 12)
                implicitHeight: 26
                radius: root.barConfig.workspaces.cornerRadius

                color: {
                    if (isUrgent) return pywal.critical;
                    if (isActive) return pywal.color1;
                    if (wsMouse.containsMouse) return Qt.rgba(pywal.foreground.r, pywal.foreground.g, pywal.foreground.b, 0.12);
                    return "transparent";
                }

                Behavior on color {
                    ColorAnimation { duration: 150 }
                }

                Text {
                    id: wsText
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: (!wsButton.isActive && wsButton.isOccupied && root.barConfig.workspaces.showOccupiedIndicator) ? -1 : 0
                    text: wsButton.wsId.toString()
                    font.family: root.barConfig.fontFamily
                    font.pixelSize: root.barConfig.fontSize
                    font.bold: wsButton.isActive || wsButton.isOccupied
                    color: {
                        if (wsButton.isUrgent) return "#101014";
                        if (wsButton.isActive) return pywal.primaryText;
                        if (wsButton.isOccupied) return pywal.foreground;
                        return pywal.mutedText;
                    }

                    Behavior on color {
                        ColorAnimation { duration: 150 }
                    }
                }

                // Occupied workspace indicator bar
                Rectangle {
                    visible: root.barConfig.workspaces.showOccupiedIndicator && wsButton.isOccupied && !wsButton.isActive && !wsButton.isUrgent
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    width: wsButton.isOtherMonitor ? 6 : 10
                    height: 2.5
                    radius: 1.5
                    color: wsButton.isOtherMonitor ? pywal.mutedText : pywal.accent
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: hypr.switchToWorkspace(wsButton.wsId)
                }
            }
        }
    }
}
