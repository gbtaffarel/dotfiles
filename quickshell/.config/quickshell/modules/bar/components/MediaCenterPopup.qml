import QtQuick 6.10
import QtQuick.Layouts 6.10
import QtQuick.Shapes 6.10
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../../config" as QsConfig
import "../../../services" as QsServices

PanelWindow {
    id: root

    property var barWindow: null
    property bool open: false

    signal requestClose()

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property var players: QsServices.Players
    readonly property var cava: QsServices.Cava

    readonly property bool isHovered: panelHover.hovered
    property bool playerMenuOpen: false
    property bool isSeeking: false
    property real seekFraction: 0

    readonly property real liveProgress: {
        if (!players.hasPlayer || players.length <= 0) return 0;
        return Math.max(0, Math.min(1, players.position / players.length));
    }
    readonly property real displayProgress: isSeeking ? seekFraction : liveProgress
    readonly property real displayPosition: isSeeking ? (seekFraction * players.length) : players.position

    function close(): void {
        playerMenuOpen = false;
        isSeeking = false;
        requestClose();
    }

    // Screen-matched overlay centered below the Clock (flush at y = bar.height so hover never drops across a gap)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-media-center"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
    }

    margins {
        top: root.barConfig.height
    }

    color: "transparent"
    implicitWidth: card.implicitWidth + 16
    implicitHeight: card.implicitHeight + 16
    visible: root.open || card.opacity > 0.01

    onOpenChanged: {
        if (!open) {
            playerMenuOpen = false;
            isSeeking = false;
        } else if (players.active && typeof players.active.positionChanged === "function") {
            players.active.positionChanged();
        }
    }

    // Activate cava only while open and playing
    Binding {
        when: root.open
        target: QsServices.Cava
        property: "active"
        value: root.open && players.isPlaying
        restoreMode: Binding.RestoreValue
    }

    // Smooth position polling only while open and playing
    Timer {
        running: root.open && players.isPlaying && !root.isSeeking
        interval: 500
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (players.active && typeof players.active.positionChanged === "function") {
                players.active.positionChanged();
            }
        }
    }

    Item {
        id: hoverRoot
        anchors.fill: parent

        // Covers the entire window including the 8px visual top margin so moving down from the bar is seamless
        HoverHandler {
            id: panelHover
        }

        Rectangle {
            id: card

            readonly property int coverSize: root.barConfig.mediaCenter.coverSize
            readonly property int ringSize: root.barConfig.mediaCenter.visualiserRingSize
            readonly property int dialSize: coverSize + ringSize * 2

            anchors.horizontalCenter: parent.horizontalCenter
            y: root.open ? 8 : -8

            implicitWidth: outerColumn.implicitWidth + 36
            implicitHeight: outerColumn.implicitHeight + 32
            width: implicitWidth
            height: implicitHeight
            radius: 20
            color: pywal.surfaceElevated
            border.width: 1
            border.color: pywal.borderSubtle

            scale: root.open ? 1.0 : 0.96
            opacity: root.open ? 1.0 : 0.0
            transformOrigin: Item.Top

            Behavior on y {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: outerColumn
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: 16
                anchors.bottomMargin: 16
                spacing: 12

                // Main Caelestia 3-column row
                RowLayout {
                    id: mainRow
                    Layout.fillWidth: true
                    spacing: 18

                    // 1. LEFT: Circular Cover + Radial Cava Visualizer (or Progress Arc fallback)
                    Item {
                        id: coverDial
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: card.dialSize
                        implicitHeight: card.dialSize

                        // Radial Cava Visualizer (active automatically when cava binary is installed)
                        Shape {
                            id: cavaVisualiser
                            anchors.fill: parent
                            visible: cava.available
                            asynchronous: true
                            preferredRendererType: Shape.CurveRenderer

                            readonly property real centerX: width / 2
                            readonly property real centerY: height / 2
                            readonly property real innerRadius: card.coverSize / 2 + 5

                            data: cavaBars.instances
                        }

                        Variants {
                            id: cavaBars
                            model: cava.available ? Array.from({ length: cava.bars }, (_, i) => i) : []

                            ShapePath {
                                id: cavaBar
                                required property int modelData

                                readonly property real val: {
                                    const arr = cava.values;
                                    const raw = (arr && modelData < arr.length) ? arr[modelData] : 0;
                                    return Math.max(0.03, Math.min(1.0, raw));
                                }
                                readonly property real angle: modelData * 2 * Math.PI / cava.bars
                                readonly property real magnitude: val * (card.ringSize - 4)
                                readonly property real cosA: Math.cos(angle)
                                readonly property real sinA: Math.sin(angle)

                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                strokeWidth: Math.max(2.5, (360 / cava.bars) * 0.42)
                                strokeColor: pywal.accent

                                startX: cavaVisualiser.centerX + (cavaVisualiser.innerRadius + strokeWidth / 2) * cosA
                                startY: cavaVisualiser.centerY + (cavaVisualiser.innerRadius + strokeWidth / 2) * sinA

                                PathLine {
                                    x: cavaVisualiser.centerX + (cavaVisualiser.innerRadius + cavaBar.strokeWidth / 2 + cavaBar.magnitude) * cavaBar.cosA
                                    y: cavaVisualiser.centerY + (cavaVisualiser.innerRadius + cavaBar.strokeWidth / 2 + cavaBar.magnitude) * cavaBar.sinA
                                }
                            }
                        }

                        // Circular Progress Arc (Caelestia Dash style — shown when cava is not installed)
                        Shape {
                            id: progressRing
                            anchors.fill: parent
                            visible: !cava.available
                            preferredRendererType: Shape.CurveRenderer

                            readonly property real cx: width / 2
                            readonly property real cy: height / 2
                            readonly property real arcRadius: card.coverSize / 2 + 9
                            readonly property real sweepTotal: 270
                            property real animatedProgress: root.displayProgress

                            Behavior on animatedProgress {
                                enabled: !root.isSeeking
                                NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
                            }

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: pywal.surfaceVariant
                                strokeWidth: 5
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: progressRing.cx
                                    centerY: progressRing.cy
                                    radiusX: progressRing.arcRadius
                                    radiusY: progressRing.arcRadius
                                    startAngle: -90 - progressRing.sweepTotal / 2
                                    sweepAngle: progressRing.sweepTotal
                                }
                            }

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: players.hasPlayer ? pywal.accent : pywal.mutedText
                                strokeWidth: 5
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: progressRing.cx
                                    centerY: progressRing.cy
                                    radiusX: progressRing.arcRadius
                                    radiusY: progressRing.arcRadius
                                    startAngle: -90 - progressRing.sweepTotal / 2
                                    sweepAngle: Math.max(0.5, progressRing.sweepTotal * progressRing.animatedProgress)
                                }
                            }
                        }

                        // Circular Album Cover
                        ClippingRectangle {
                            id: coverArt
                            anchors.centerIn: parent
                            width: card.coverSize
                            height: card.coverSize
                            radius: width / 2
                            color: pywal.surfaceVariant

                            Text {
                                anchors.centerIn: parent
                                text: players.hasPlayer ? players.playerIcon : ""
                                font.family: root.barConfig.iconFontFamily
                                font.pixelSize: 42
                                color: pywal.mutedText
                                visible: !players.hasPlayer || artImage.status !== Image.Ready
                            }

                            Image {
                                id: artImage
                                anchors.fill: parent
                                source: players.trackArtUrl
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: card.coverSize * 2
                                sourceSize.height: card.coverSize * 2
                            }
                        }
                    }

                    // 2. CENTER: Track Info, Expressive Controls, Seekbar & Player Actions
                    ColumnLayout {
                        id: detailsCol
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: 272
                        spacing: 6

                        // Track Title
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: players.hasPlayer ? (players.title || players.identity || "Título desconhecido") : "Sem mídia"
                            font.family: root.barConfig.fontFamily
                            font.pixelSize: 15
                            font.bold: true
                            color: players.hasPlayer ? pywal.accent : pywal.foreground
                            elide: Text.ElideRight
                        }

                        // Album
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            visible: players.hasPlayer && players.album.length > 0
                            text: players.album
                            font.family: root.barConfig.fontFamily
                            font.pixelSize: 11
                            color: pywal.mutedText
                            elide: Text.ElideRight
                        }

                        // Artist / Empty state subtitle
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: players.hasPlayer ? (players.artist || players.identity || "Artista desconhecido") : "Toque alguma música para controlar por aqui"
                            font.family: root.barConfig.fontFamily
                            font.pixelSize: 13
                            color: players.hasPlayer ? pywal.foreground : pywal.mutedText
                            elide: Text.ElideRight
                            wrapMode: players.hasPlayer ? Text.NoWrap : Text.WordWrap
                        }

                        // Expressive Media Controls (Previous / Play-Pause / Next)
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 6
                            Layout.bottomMargin: 4
                            spacing: 10

                            // Previous
                            Rectangle {
                                id: prevControl
                                implicitWidth: prevArea.pressed ? 44 : 38
                                implicitHeight: 38
                                radius: prevArea.pressed ? 10 : 19
                                color: prevArea.containsMouse && players.canGoPrevious ? pywal.surfaceVariant : "transparent"
                                opacity: players.canGoPrevious ? 1.0 : 0.35

                                Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 140 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    font.family: root.barConfig.iconFontFamily
                                    font.pixelSize: 18
                                    color: prevArea.containsMouse && players.canGoPrevious ? pywal.accent : pywal.foreground
                                }

                                MouseArea {
                                    id: prevArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: players.canGoPrevious
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: players.previous()
                                }
                            }

                            // Play / Pause Expressive Pill
                            Rectangle {
                                id: playControl
                                implicitWidth: playArea.pressed ? 64 : (players.isPlaying ? 56 : 44)
                                implicitHeight: 42
                                radius: playArea.pressed ? 10 : (players.isPlaying ? 14 : 21)
                                color: players.isPlaying ? pywal.color1 : pywal.surfaceVariant
                                opacity: players.canTogglePlaying ? 1.0 : 0.4

                                Behavior on implicitWidth { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 180 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: players.statusIcon
                                    font.family: root.barConfig.iconFontFamily
                                    font.pixelSize: 20
                                    color: players.isPlaying ? pywal.primaryText : pywal.accent
                                }

                                MouseArea {
                                    id: playArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: players.canTogglePlaying
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: players.playPause()
                                }
                            }

                            // Next
                            Rectangle {
                                id: nextControl
                                implicitWidth: nextArea.pressed ? 44 : 38
                                implicitHeight: 38
                                radius: nextArea.pressed ? 10 : 19
                                color: nextArea.containsMouse && players.canGoNext ? pywal.surfaceVariant : "transparent"
                                opacity: players.canGoNext ? 1.0 : 0.35

                                Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 140 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    font.family: root.barConfig.iconFontFamily
                                    font.pixelSize: 18
                                    color: nextArea.containsMouse && players.canGoNext ? pywal.accent : pywal.foreground
                                }

                                MouseArea {
                                    id: nextArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: players.canGoNext
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: players.next()
                                }
                            }
                        }

                        // Interactive Seekbar
                        Item {
                            id: seekBarContainer
                            Layout.fillWidth: true
                            implicitHeight: 18

                            readonly property bool canSeekNow: players.hasPlayer && players.canSeek && players.length > 0

                            Rectangle {
                                id: seekTrack
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: seekMouse.containsMouse || root.isSeeking ? 7 : 5
                                radius: height / 2
                                color: pywal.surfaceVariant

                                Behavior on height { NumberAnimation { duration: 120 } }

                                Rectangle {
                                    id: seekFill
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: Math.max(0, Math.min(parent.width, parent.width * root.displayProgress))
                                    radius: parent.radius
                                    color: pywal.accent
                                }
                            }

                            Rectangle {
                                visible: seekBarContainer.canSeekNow && (seekMouse.containsMouse || root.isSeeking)
                                width: 12
                                height: 12
                                radius: 6
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, seekTrack.width * root.displayProgress - width / 2))
                                color: pywal.accent
                                border.width: 2
                                border.color: pywal.background
                            }

                            MouseArea {
                                id: seekMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: seekBarContainer.canSeekNow ? Qt.PointingHandCursor : Qt.ArrowCursor

                                function fractionFor(mx) {
                                    return Math.max(0, Math.min(1, mx / Math.max(1, seekTrack.width)));
                                }

                                onPressed: mouse => {
                                    if (!seekBarContainer.canSeekNow) return;
                                    root.isSeeking = true;
                                    root.seekFraction = fractionFor(mouse.x);
                                }
                                onPositionChanged: mouse => {
                                    if (pressed && root.isSeeking) {
                                        root.seekFraction = fractionFor(mouse.x);
                                    }
                                }
                                onReleased: mouse => {
                                    if (!root.isSeeking) return;
                                    const frac = fractionFor(mouse.x);
                                    root.seekFraction = frac;
                                    players.setPosition(frac * players.length);
                                    root.isSeeking = false;
                                }
                                onWheel: wheel => {
                                    if (!seekBarContainer.canSeekNow) return;
                                    players.seek(wheel.angleDelta.y > 0 ? 10 : -10);
                                }
                            }
                        }

                        // Timestamps row
                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: players.length > 0 ? players.formatLength(root.displayPosition) : "--:--"
                                font.family: root.barConfig.fontFamily
                                font.pixelSize: 11
                                color: pywal.mutedText
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: players.length > 0 ? players.formatLength(players.length) : "--:--"
                                font.family: root.barConfig.fontFamily
                                font.pixelSize: 11
                                color: pywal.mutedText
                            }
                        }

                        // Bottom Player Actions: Raise + Player Selector + Quit
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 4
                            spacing: 8

                            // Focus / Raise Player Window
                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 30
                                radius: 10
                                color: raiseMouse.containsMouse && players.canRaise ? pywal.surfaceVariant : "transparent"
                                opacity: players.canRaise ? 1.0 : 0.35

                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    font.family: root.barConfig.iconFontFamily
                                    font.pixelSize: 14
                                    color: raiseMouse.containsMouse && players.canRaise ? pywal.accent : pywal.foreground
                                }

                                MouseArea {
                                    id: raiseMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: players.canRaise
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        players.raise();
                                        root.close();
                                    }
                                }
                            }

                            // Player Selector Split Pill
                            Rectangle {
                                id: playerSelectorBtn
                                implicitWidth: Math.min(174, selectorRow.implicitWidth + 20)
                                implicitHeight: 30
                                radius: 15
                                color: (selectorMouse.containsMouse && players.list.length > 1) || root.playerMenuOpen ? pywal.color1 : pywal.surfaceVariant
                                opacity: players.hasPlayer ? 1.0 : 0.6

                                Behavior on color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    id: selectorRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        text: players.hasPlayer ? players.playerIcon : ""
                                        font.family: root.barConfig.iconFontFamily
                                        font.pixelSize: 14
                                        color: ((selectorMouse.containsMouse && players.list.length > 1) || root.playerMenuOpen) ? pywal.primaryText : pywal.accent
                                    }

                                    Text {
                                        text: players.hasPlayer ? players.nameForPlayer(players.active) : "Sem players"
                                        font.family: root.barConfig.fontFamily
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: ((selectorMouse.containsMouse && players.list.length > 1) || root.playerMenuOpen) ? pywal.primaryText : pywal.foreground
                                        Layout.maximumWidth: 110
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: players.list.length > 1
                                        text: root.playerMenuOpen ? "▴" : "▾"
                                        font.family: root.barConfig.fontFamily
                                        font.pixelSize: 12
                                        color: ((selectorMouse.containsMouse && players.list.length > 1) || root.playerMenuOpen) ? pywal.primaryText : pywal.mutedText
                                    }
                                }

                                MouseArea {
                                    id: selectorMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: players.list.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        if (players.list.length > 1) {
                                            root.playerMenuOpen = !root.playerMenuOpen;
                                        }
                                    }
                                }
                            }

                            // Quit Player
                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 30
                                radius: 10
                                color: quitMouse.containsMouse && players.canQuit ? Qt.rgba(pywal.critical.r, pywal.critical.g, pywal.critical.b, 0.2) : "transparent"
                                opacity: players.canQuit ? 1.0 : 0.35

                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    font.family: root.barConfig.iconFontFamily
                                    font.pixelSize: 14
                                    color: quitMouse.containsMouse && players.canQuit ? pywal.critical : pywal.foreground
                                }

                                MouseArea {
                                    id: quitMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: players.canQuit
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: players.quit()
                                }
                            }
                        }
                    }

                    // 3. RIGHT (optional via BarConfig): Animated Bongo Cat synced with playback
                    Item {
                        id: bongoCatPanel
                        visible: root.barConfig.mediaCenter.showBongoCat
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 118
                        implicitHeight: card.dialSize

                        AnimatedImage {
                            anchors.centerIn: parent
                            width: 110
                            height: 110
                            source: Qt.resolvedUrl("../../../assets/bongocat.gif")
                            playing: root.open && players.isPlaying
                            asynchronous: true
                            fillMode: AnimatedImage.PreserveAspectFit
                            opacity: players.isPlaying ? 1.0 : 0.6

                            Behavior on opacity {
                                NumberAnimation { duration: 200 }
                            }
                        }
                    }
                }

                // Inline Expandable Player Selector Drawer
                Rectangle {
                    id: playerDrawer
                    visible: root.playerMenuOpen && players.list.length > 1
                    Layout.fillWidth: true
                    implicitHeight: playerListCol.implicitHeight + 12
                    radius: 12
                    color: pywal.surfaceVariant
                    border.width: 1
                    border.color: pywal.borderSubtle

                    ColumnLayout {
                        id: playerListCol
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 3

                        Repeater {
                            model: players.list

                            delegate: Rectangle {
                                id: playerRowItem
                                required property var modelData
                                readonly property bool isCurrent: modelData === players.active

                                Layout.fillWidth: true
                                implicitHeight: 28
                                radius: 8
                                color: rowMouse.containsMouse ? pywal.color1 : (isCurrent ? Qt.rgba(pywal.color1.r, pywal.color1.g, pywal.color1.b, 0.28) : "transparent")

                                Behavior on color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Text {
                                        text: players.iconForPlayer(playerRowItem.modelData)
                                        font.family: root.barConfig.iconFontFamily
                                        font.pixelSize: 15
                                        color: rowMouse.containsMouse ? pywal.primaryText : pywal.accent
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: players.nameForPlayer(playerRowItem.modelData) + (playerRowItem.modelData?.trackTitle ? " — " + playerRowItem.modelData.trackTitle : "")
                                        font.family: root.barConfig.fontFamily
                                        font.pixelSize: 12
                                        font.bold: playerRowItem.isCurrent
                                        color: rowMouse.containsMouse ? pywal.primaryText : pywal.foreground
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: playerRowItem.isCurrent
                                        text: "✓"
                                        font.family: root.barConfig.fontFamily
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: rowMouse.containsMouse ? pywal.primaryText : pywal.accent
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        players.selectPlayer(playerRowItem.modelData);
                                        root.playerMenuOpen = false;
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
