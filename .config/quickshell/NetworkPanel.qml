import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    implicitWidth:  240
    implicitHeight: 120
    color: "transparent"
    visible: false

    mask: Region { item: bg }

    anchor {
        window: null
        rect.x: 0; rect.y: 0
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    }

    property string ssid:   ""
    property int    signal: 0
    property bool   wifiOn: true

    // ── read active SSID + signal ─────────────────────────────────────
    Process {
        id: readWifi
        command: ["sh", "-c",
            "nmcli -t -f active,ssid,signal dev wifi 2>/dev/null | grep '^yes:' | head -1"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split(":")
                if (parts.length >= 3) {
                    popup.ssid   = parts[1]
                    popup.signal = parseInt(parts[2]) || 0
                    popup.wifiOn = true
                } else {
                    popup.ssid   = ""
                    popup.wifiOn = false
                }
            }
        }
        onExited: {
            if (popup.ssid === "" && popup.wifiOn) {
                popup.wifiOn = false
            }
        }
    }

    Process {
        id: wifiToggle
        property bool enable: true
        command: ["nmcli", "radio", "wifi", enable ? "on" : "off"]
        running: false
        onExited: readWifi.running = true
    }

    Process {
        id: openNetworkSettings
        command: ["nm-connection-editor"]
        running: false
        onStarted: popup.close()
    }

    function toggle(parentWindow, xPos, yPos) {
        if (visible) { visible = false; return }
        anchor.window = parentWindow
        anchor.rect.x = xPos
        anchor.rect.y = yPos
        readWifi.running = true
        visible = true
    }

    function close() { visible = false }

    function signalIcon() {
        if (!wifiOn || signal === 0) return "󰖪"
        if (signal < 30) return "󰤟"
        if (signal < 55) return "󰤢"
        if (signal < 75) return "󰤥"
        return "󰤨"
    }

    // ── UI ────────────────────────────────────────────────────────────
    Rectangle {
        id: bg
        anchors.fill: parent
        color: "#dd1F1F28"
        radius: 12
        border.color: Theme.sumiInk6
        border.width: 1

        Column {
            anchors { fill: parent; margins: 14 }
            spacing: 10

            // status
            RowLayout {
                width: parent.width

                Text {
                    text: popup.signalIcon() + "  " +
                          (popup.wifiOn
                           ? (popup.ssid !== "" ? popup.ssid : "No connection")
                           : "WiFi off")
                    color: popup.wifiOn && popup.ssid !== "" ? Theme.springBlue : Theme.fujiGray
                    font { pixelSize: Theme.fontSize; family: Theme.fontFamily }
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    visible: popup.wifiOn && popup.signal > 0
                    text: popup.signal + "%"
                    color: Theme.fujiGray
                    font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                }
            }

            // signal strength bar
            Rectangle {
                visible: popup.wifiOn && popup.signal > 0
                width: parent.width; height: 4; radius: 2
                color: Theme.sumiInk6
                Rectangle {
                    width: (popup.signal / 100) * parent.width
                    height: parent.height; radius: 2
                    color: popup.signal > 60 ? Theme.springGreen
                                             : popup.signal > 30 ? Theme.carpYellow
                                                                 : Theme.autumnRed
                }
            }

            // action buttons
            RowLayout {
                width: parent.width; spacing: 8

                Rectangle {
                    Layout.fillWidth: true; height: 26; radius: 6
                    color: wifiTogHov.containsMouse ? Theme.waveBlue1 : Theme.sumiInk4
                    Text {
                        anchors.centerIn: parent
                        text: popup.wifiOn ? "Disable WiFi" : "Enable WiFi"
                        color: Theme.oldWhite
                        font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                    }
                    MouseArea {
                        id: wifiTogHov; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            wifiToggle.enable = !popup.wifiOn
                            wifiToggle.running = true
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 26; radius: 6
                    color: nmHov.containsMouse ? Theme.waveBlue1 : Theme.sumiInk4
                    Text {
                        anchors.centerIn: parent
                        text: "Settings"
                        color: Theme.oldWhite
                        font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                    }
                    MouseArea {
                        id: nmHov; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: openNetworkSettings.running = true
                    }
                }
            }
        }
    }
}
