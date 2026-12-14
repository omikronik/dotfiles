import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    implicitWidth:  260
    implicitHeight: 80
    color: "transparent"
    visible: false

    mask: Region { item: bg }

    anchor {
        window: null
        rect.x: 0; rect.y: 0
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    }

    property real  brightness:    0.5
    property int   maxRaw:        255
    property bool  maxLoaded:     false
    // Guard: true while a readback is in progress so the slider's onValueChanged
    // does not trigger a write back to the hardware.
    property bool  _loading:      false

    // ── read max once (on first open, not at startup) ─────────────────
    Process {
        id: readMax
        command: ["sh", "-c",
            "cat /sys/class/backlight/amdgpu_bl1/max_brightness 2>/dev/null || echo 65535"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim())
                if (v > 0) { popup.maxRaw = v; popup.maxLoaded = true }
                readCurrent.running = true
            }
        }
    }

    // ── read current ─────────────────────────────────────────────────
    Process {
        id: readCurrent
        command: ["sh", "-c",
            "cat /sys/class/backlight/amdgpu_bl1/actual_brightness 2>/dev/null || echo 32768"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim())
                if (!isNaN(v)) {
                    popup._loading = true
                    popup.brightness = v / popup.maxRaw
                    brightSlider.value = popup.brightness
                    popup._loading = false
                }
            }
        }
    }

    // ── set brightness (debounced via timer) ─────────────────────────
    property string _pendingPct: "50%"

    Process {
        id: setProc
        command: ["brightnessctl", "s", popup._pendingPct]
        running: false
    }

    Timer {
        id: debounce
        interval: 80; repeat: false
        onTriggered: setProc.running = true
    }

    function applyBrightness(val) {
        if (popup._loading) return
        popup.brightness    = val
        popup._pendingPct   = Math.round(val * 100) + "%"
        debounce.restart()
    }

    // ── public API ────────────────────────────────────────────────────
    function toggle(parentWindow, xPos, yPos) {
        if (visible) { visible = false; return }
        anchor.window = parentWindow
        anchor.rect.x = xPos
        anchor.rect.y = yPos
        if (popup.maxLoaded) readCurrent.running = true
        else readMax.running = true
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
            spacing: 10

            RowLayout {
                width: parent.width

                Text {
                    text: "☀  Brightness"
                    color: Theme.carpYellow
                    font { pixelSize: Theme.fontSize; family: Theme.fontFamily }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: Math.round(brightSlider.value * 100) + "%"
                    color: Theme.fujiGray
                    font { pixelSize: Theme.fontSize; family: Theme.fontFamily }
                }
            }

            SliderControl {
                id: brightSlider
                width: parent.width
                value: popup.brightness
                fillColor: Theme.carpYellow
                onValueChanged: popup.applyBrightness(brightSlider.value)
            }
        }
    }
}
