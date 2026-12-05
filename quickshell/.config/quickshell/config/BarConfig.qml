import QtQuick 6.10

QtObject {
    // Bar geometry & background
    readonly property int height: 38
    readonly property real backgroundOpacity: 0.72
    readonly property int pillHeight: 28
    readonly property int pillRadius: 8
    readonly property int sectionSpacing: 10

    // Standardized bar typography & icon sizing
    readonly property string fontFamily: "OpenMono Nerd"
    readonly property string iconFontFamily: "JetBrainsMono Nerd Font Propo"
    readonly property int fontSize: 15
    readonly property int iconSize: 20

    // Workspaces configuration
    readonly property var workspaces: QtObject {
        property int persistentCount: 5
        property bool showOccupiedIndicator: true
        property int cornerRadius: 4
    }

    // Multimedia Center (Caelestia-inspired) configuration
    readonly property var mediaCenter: QtObject {
        property bool showBongoCat: true
        property int coverSize: 132
        property int visualiserRingSize: 24
        property int barMaxTextWidth: 260
    }

    // Clock & Calendar configuration
    readonly property var clock: QtObject {
        property bool enableCalendarOnRightClick: true
    }

    // Hardware alert thresholds
    readonly property var alerts: QtObject {
        property int cpuTempWarning: 75
        property int cpuTempCritical: 85
        property int batteryLow: 20
        property int batteryCritical: 10
    }
}
