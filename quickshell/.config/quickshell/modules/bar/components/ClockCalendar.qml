import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../../config" as QsConfig
import "../../../services" as QsServices

Rectangle {
    id: root

    readonly property var barConfig: QsConfig.Config.bar
    readonly property var pywal: QsServices.Pywal
    readonly property var time: QsServices.Time
    readonly property date todayDate: time.date

    property int monthOffset: 0

    readonly property date viewDate: new Date(todayDate.getFullYear(), todayDate.getMonth() + monthOffset, 1)
    readonly property int viewYear: viewDate.getFullYear()
    readonly property int viewMonth: viewDate.getMonth()
    readonly property bool isCurrentMonthView: viewYear === todayDate.getFullYear() && viewMonth === todayDate.getMonth()
    readonly property int todayDay: todayDate.getDate()

    readonly property string monthTitle: {
        const raw = viewDate.toLocaleDateString(Qt.locale("pt_BR"), "MMMM 'de' yyyy");
        return raw ? (raw.charAt(0).toUpperCase() + raw.slice(1)) : "";
    }

    implicitWidth: 256
    implicitHeight: 244
    width: implicitWidth
    height: implicitHeight
    radius: 12
    color: pywal.surfaceElevated
    border.width: 1
    border.color: pywal.borderSubtle

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        // Month Year Header with navigation
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 6
                color: prevMouse.containsMouse ? pywal.surfaceVariant : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    font.family: root.barConfig.fontFamily
                    font.pixelSize: 16
                    font.bold: true
                    color: prevMouse.containsMouse ? pywal.accent : pywal.foreground
                }

                MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.monthOffset -= 1
                }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.monthTitle
                font.family: root.barConfig.fontFamily
                font.pixelSize: 13
                font.bold: true
                color: pywal.foreground
                elide: Text.ElideRight

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.monthOffset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.monthOffset = 0
                }
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 6
                color: nextMouse.containsMouse ? pywal.surfaceVariant : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "›"
                    font.family: root.barConfig.fontFamily
                    font.pixelSize: 16
                    font.bold: true
                    color: nextMouse.containsMouse ? pywal.accent : pywal.foreground
                }

                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.monthOffset += 1
                }
            }
        }

        // Days of week header
        RowLayout {
            Layout.fillWidth: true
            spacing: 2

            Repeater {
                model: ["Do", "Se", "Te", "Qa", "Qi", "Se", "Sa"]
                delegate: Text {
                    required property string modelData
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.family: root.barConfig.fontFamily
                    font.pixelSize: 11
                    font.bold: true
                    color: pywal.accent
                }
            }
        }

        // Days Grid
        GridLayout {
            id: daysGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            rows: 6
            rowSpacing: 2
            columnSpacing: 2

            readonly property int firstDayOfWeek: new Date(root.viewYear, root.viewMonth, 1).getDay()
            readonly property int daysInMonth: new Date(root.viewYear, root.viewMonth + 1, 0).getDate()
            readonly property int prevMonthDays: new Date(root.viewYear, root.viewMonth, 0).getDate()

            Repeater {
                model: 42

                delegate: Rectangle {
                    id: dayCell
                    required property int index

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 6

                    readonly property int dayOffset: index - daysGrid.firstDayOfWeek + 1
                    readonly property bool isCurrentMonth: dayOffset >= 1 && dayOffset <= daysGrid.daysInMonth
                    readonly property bool isToday: root.isCurrentMonthView && isCurrentMonth && dayOffset === root.todayDay
                    readonly property int displayDay: {
                        if (dayOffset < 1) {
                            return daysGrid.prevMonthDays + dayOffset;
                        } else if (dayOffset > daysGrid.daysInMonth) {
                            return dayOffset - daysGrid.daysInMonth;
                        }
                        return dayOffset;
                    }

                    color: isToday ? pywal.color1 : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: dayCell.displayDay.toString()
                        font.family: root.barConfig.fontFamily
                        font.pixelSize: 12
                        font.bold: dayCell.isToday
                        color: dayCell.isToday ? pywal.primaryText : (dayCell.isCurrentMonth ? pywal.foreground : Qt.rgba(pywal.foreground.r, pywal.foreground.g, pywal.foreground.b, 0.3))
                    }
                }
            }
        }
    }
}
