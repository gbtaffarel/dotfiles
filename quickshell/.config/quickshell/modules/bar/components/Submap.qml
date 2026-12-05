import QtQuick 6.10
import Quickshell
import "../../../config" as QsConfig
import "../../../services" as QsServices

Rectangle {
    id: root
    
    readonly property var barConfig: QsConfig.Config.bar
    readonly property var hypr: QsServices.Hypr
    readonly property bool hasSubmap: hypr.currentSubmap !== ""
    
    implicitWidth: submapText.implicitWidth + 16
    implicitHeight: 28
    radius: 8
    color: "#e35149"
    visible: hasSubmap
    
    Text {
        id: submapText
        anchors.centerIn: parent
        text: hypr.currentSubmap.toUpperCase()
        font.family: root.barConfig.fontFamily
        font.pixelSize: root.barConfig.fontSize
        font.bold: true
        color: "black"
    }
}
