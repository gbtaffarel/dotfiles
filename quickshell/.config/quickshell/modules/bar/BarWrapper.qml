import Quickshell
import Quickshell.Wayland
import QtQuick 6.10
import "../../config" as QsConfig

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window

            property var modelData
            screen: modelData

            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell-bar"

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: QsConfig.Config.bar.height
            color: "transparent"

            Loader {
                id: barLoader
                anchors.fill: parent
                source: "Bar.qml"

                onStatusChanged: {
                    if (status === Loader.Ready) {
                        item.screen = Qt.binding(() => modelData);
                        item.barWindow = Qt.binding(() => window);
                    }
                }
            }
        }
    }
}
