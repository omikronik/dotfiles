import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    implicitWidth:  260
    implicitHeight: 120
    color: "transparent"
    visible: false

    mask: Region { item: bg }

    anchor {
        window: null
        rect.x: 0; rect.y: 0
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    }

    property int  volume: 50
    property bool muted:  false

    // Emitted whenever volume or mute changes so Bar can update its icon immediately.
    signal barStateChanged(int vol, bool muted)

    // ── read volume ───────────────────────────────────────────────────
    Process {
        id: readVol
        command: ["sh", "-c",
            "pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -Eo '[0-9]+%' | head -1 | tr -d '%' || echo 50"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim())
                if (!isNaN(v)) {
                    popup.volume = v
                    popup.barStateChanged(v, popup.muted)
                }
            }
        }
    }

    Process {
        id: readMute
        command: ["sh", "-c", "pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null || echo 'Mute: no'"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var m = data.includes("yes")
                popup.muted = m
                popup.barStateChanged(popup.volume, m)
            }
        }
    }

    // ── set volume (debounced) ────────────────────────────────────────
    property string _pendingVol: "50%"

    Process {
        id: setVol
        command: ["pactl", "set-sink-volume", "@DEFAULT_SINK@", popup._pendingVol]
        running: false
    }

    Timer {
        id: debounce
        interval: 80; repeat: false
        onTriggered: setVol.running = true
    }

    // ── toggle mute ───────────────────────────────────────────────────
    Process {
        id: toggleMute
        command: ["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"]
        running: false
        onExited: readMute.running = true
    }

    // ── open mixer ────────────────────────────────────────────────────
    Process {
        id: openMixer
        command: ["pavucontrol"]
        running: false
    }

    function applyVolume(val) {
        var v = Math.round(val)
        popup.volume      = v
        popup._pendingVol = v + "%"
        popup.barStateChanged(v, popup.muted)
        debounce.restart()
    }

    function toggle(parentWindow, xPos, yPos) {
        if (visible) { visible = false; return }
        anchor.window = parentWindow
        anchor.rect.x = xPos
        anchor.rect.y = yPos
        readVol.running  = true
        readMute.running = true
        visible = true
    }

    function close() { visible = false }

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
            spacing: 8

            RowLayout {
                width: parent.width
                Text {
                    text: popup.muted ? "🔇  Muted" : "🔊  Volume"
                    color: popup.muted ? Theme.fujiGray : Theme.springBlue
                    font { pixelSize: Theme.fontSize; family: Theme.fontFamily }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: popup.volume + "%"
                    color: Theme.fujiGray
                    font { pixelSize: Theme.fontSize; family: Theme.fontFamily }
                }
            }

            SliderControl {
                width: parent.width
                value: popup.volume
                minValue: 0; maxValue: 150
                fillColor: popup.muted ? Theme.fujiGray : Theme.springBlue
                onValueChanged: popup.applyVolume(value)
            }

            RowLayout {
                width: parent.width
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true; height: 26; radius: 6
                    color: muteHov.containsMouse ? Theme.waveBlue1 : Theme.sumiInk4
                    Text {
                        anchors.centerIn: parent
                        text: popup.muted ? "Unmute" : "Mute"
                        color: Theme.oldWhite
                        font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                    }
                    MouseArea {
                        id: muteHov; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: toggleMute.running = true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 26; radius: 6
                    color: mixerHov.containsMouse ? Theme.waveBlue1 : Theme.sumiInk4
                    Text {
                        anchors.centerIn: parent
                        text: "Open mixer"
                        color: Theme.oldWhite
                        font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                    }
                    MouseArea {
                        id: mixerHov; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { openMixer.running = true; popup.close() }
                    }
                }
            }
        }
    }
}
