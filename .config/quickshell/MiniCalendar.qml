import QtQuick
import QtQuick.Layouts

Item {
    id: cal

    property date today: new Date()
    property int viewMonth: today.getMonth()
    property int viewYear:  today.getFullYear()

    implicitWidth:  220
    implicitHeight: 220

    function daysInMonth(y, m) { return new Date(y, m + 1, 0).getDate() }
    function firstDow(y, m)    { return (new Date(y, m, 1).getDay() + 6) % 7 }  // Mon = 0

    function prevMonth() {
        if (cal.viewMonth === 0) { cal.viewMonth = 11; cal.viewYear-- }
        else cal.viewMonth--
    }
    function nextMonth() {
        if (cal.viewMonth === 11) { cal.viewMonth = 0; cal.viewYear++ }
        else cal.viewMonth++
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 6

        // ── navigation row ──────────────────────────────────────────
        RowLayout {
            width: parent.width

            Rectangle {
                width: 22; height: 22; radius: 4
                color: prevHov.containsMouse ? Theme.waveBlue1 : "transparent"
                Text { anchors.centerIn: parent; text: "◀"; color: Theme.oldWhite
                       font { pixelSize: 11; family: Theme.fontFamily } }
                MouseArea { id: prevHov; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor; onClicked: cal.prevMonth() }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDate(new Date(cal.viewYear, cal.viewMonth, 1), "MMMM yyyy")
                color: Theme.fujiWhite
                font { pixelSize: Theme.fontSize; bold: true; family: Theme.fontFamily }
            }

            Rectangle {
                width: 22; height: 22; radius: 4
                color: nextHov.containsMouse ? Theme.waveBlue1 : "transparent"
                Text { anchors.centerIn: parent; text: "▶"; color: Theme.oldWhite
                       font { pixelSize: 11; family: Theme.fontFamily } }
                MouseArea { id: nextHov; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor; onClicked: cal.nextMonth() }
            }
        }

        // ── day-of-week headers ──────────────────────────────────────
        Row {
            width: parent.width
            Repeater {
                model: ["M","T","W","T","F","S","S"]
                Text {
                    width: Math.floor(200 / 7)
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.fujiGray
                    font { pixelSize: 11; family: Theme.fontFamily }
                }
            }
        }

        // ── day grid ─────────────────────────────────────────────────
        Grid {
            columns: 7
            width: parent.width
            rowSpacing: 2

            Repeater {
                model: {
                    var o = cal.firstDow(cal.viewYear, cal.viewMonth)
                    var d = cal.daysInMonth(cal.viewYear, cal.viewMonth)
                    var cells = []
                    for (var i = 0; i < o; i++) cells.push(0)
                    for (var n = 1; n <= d; n++) cells.push(n)
                    while (cells.length % 7) cells.push(0)
                    return cells
                }

                Rectangle {
                    width: Math.floor(200 / 7); height: 24; radius: 4

                    property bool isToday:
                        modelData > 0 &&
                        modelData === cal.today.getDate() &&
                        cal.viewMonth === cal.today.getMonth() &&
                        cal.viewYear  === cal.today.getFullYear()

                    color: isToday ? Theme.waveBlue2 : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: modelData > 0 ? modelData : ""
                        color: parent.isToday ? Theme.fujiWhite : Theme.oldWhite
                        font { pixelSize: 11; family: Theme.fontFamily; bold: parent.isToday }
                    }
                }
            }
        }
    }
}
