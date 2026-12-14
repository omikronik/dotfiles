import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 32
    // Transparent so Hyprland only blurs behind the pill shapes (non-zero alpha).
    // ignore_alpha = 0 in hyprland.lua skips fully transparent pixels.
    // The explicit mask keeps the full-bar input region active despite transparency.
    color: "transparent"
    mask: Region { item: barInputArea }

    // Input region covers the full bar area so clicks work everywhere on the bar.
    Item { id: barInputArea; anchors.fill: parent }

    // ── popup windows ─────────────────────────────────────────────────
    CalendarPopup   { id: calPopup    }
    BrightnessPanel { id: brightPanel }
    AudioPanel {
        id: audioPanel
        onBarStateChanged: (vol, muted) => { root.volume = vol; root.muted = muted }
    }
    NetworkPanel    { id: netPanel    }
    PowerPanel      { id: powerPanel  }

    property bool anyPopupOpen: calPopup.visible  || brightPanel.visible ||
                                audioPanel.visible || netPanel.visible    || powerPanel.visible

    function closeAll() {
        calPopup.close(); brightPanel.close()
        audioPanel.close(); netPanel.close(); powerPanel.close()
    }

    // ── bar state ─────────────────────────────────────────────────────
    property bool   kbEnabled:     true
    property int    volume:        50
    property bool   muted:         false
    property int    brightness:    75
    property int    battery:       100
    property string batteryStatus: "Unknown"
    property string networkSSID:   ""
    property string powerProfile:  "balanced"

    // ── KB init – create status file on first launch so toggle works ─
    Process {
        id: initKb
        command: ["sh", "-c",
            "test -f $XDG_RUNTIME_DIR/keyboard.status || printf 'true' > $XDG_RUNTIME_DIR/keyboard.status"]
        running: true
        onExited: kbStatusProc.running = true
    }

    Process {
        id: kbStatusProc
        command: ["/usr/bin/fish", "-c", "~/dotfiles/waybar-kb-status.fish"]
        running: false
        stdout: SplitParser {
            onRead: data => { root.kbEnabled = data.trim().toUpperCase() === "ON" }
        }
    }

    Process {
        id: kbToggleProc
        command: ["/usr/bin/fish", "-c", "~/dotfiles/toggle-laptop-kb.fish"]
        running: false
        onExited: kbStatusProc.running = true
    }

    // ── volume ────────────────────────────────────────────────────────
    Process {
        id: readVolume
        command: ["sh", "-c",
            "pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -Eo '[0-9]+%' | head -1 | tr -d '%' || echo 50"]
        running: true
        stdout: SplitParser {
            onRead: data => { var v = parseInt(data.trim()); if (!isNaN(v)) root.volume = v }
        }
    }

    Process {
        id: readMute
        command: ["sh", "-c", "pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null || echo 'Mute: no'"]
        running: true
        stdout: SplitParser { onRead: data => { root.muted = data.includes("yes") } }
    }

    // ── brightness – direct sysfs read, avoids slow device iteration ─
    Process {
        id: readBrightness
        command: ["sh", "-c",
            "awk 'FNR==1{a=$1} FNR==2{printf \"%d\\n\",a*100/$1}' " +
            "/sys/class/backlight/amdgpu_bl1/actual_brightness " +
            "/sys/class/backlight/amdgpu_bl1/max_brightness 2>/dev/null || echo 50"]
        running: true
        stdout: SplitParser {
            onRead: data => { var v = parseInt(data.trim()); if (!isNaN(v)) root.brightness = v }
        }
    }

    // ── battery ───────────────────────────────────────────────────────
    Process {
        id: readBattery
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1 || echo 0"]
        running: true
        stdout: SplitParser {
            onRead: data => { var v = parseInt(data.trim()); if (!isNaN(v)) root.battery = v }
        }
    }

    Process {
        id: readBattStatus
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1 || echo Unknown"]
        running: true
        stdout: SplitParser { onRead: data => { if (data.trim()) root.batteryStatus = data.trim() } }
    }

    // ── network ───────────────────────────────────────────────────────
    Process {
        id: readNetwork
        command: ["sh", "-c",
            "nmcli -t -f active,ssid dev wifi 2>/dev/null | grep '^yes:' | cut -d: -f2 | head -1 || echo ''"]
        running: true
        stdout: SplitParser { onRead: data => { root.networkSSID = data.trim() } }
    }

    // ── power profile ─────────────────────────────────────────────────
    Process {
        id: readProfile
        command: ["powerprofilesctl", "get"]
        running: true
        stdout: SplitParser { onRead: data => { if (data.trim()) root.powerProfile = data.trim() } }
    }

    // ── polling ───────────────────────────────────────────────────────
    Timer {
        interval: 3000; running: true; repeat: true
        onTriggered: {
            readVolume.running     = true
            readMute.running       = true
            readBrightness.running = true
            readBattery.running    = true
            readBattStatus.running = true
            readNetwork.running    = true
            readProfile.running    = true
        }
    }

    // ── icon helpers ──────────────────────────────────────────────────
    function batteryIcon() {
        if (batteryStatus === "Charging" || batteryStatus === "Full") return "⚡"
        if (battery > 60) return "🔋"
        if (battery > 20) return "🪫"
        return "🪫"
    }

    function profileIcon() {
        if (powerProfile === "performance") return "⚡"
        if (powerProfile === "power-saver") return "🌿"
        return "⚖"
    }

    function volumeIcon() {
        if (muted || volume === 0) return "🔇"
        if (volume < 40)           return "🔈"
        if (volume < 80)           return "🔉"
        return "🔊"
    }

    function networkIcon() {
        return networkSSID !== "" ? "󰤨" : "󰖪"
    }

    // ── layout ────────────────────────────────────────────────────────
    Item {
        anchors.fill: parent
        anchors.margins: 3

        // ── LEFT pill ────────────────────────────────────────────────
        Rectangle {
            id: leftPill
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: "#e02A2A37"
            radius: 11
            implicitWidth:  leftRow.implicitWidth + 16
            implicitHeight: leftRow.implicitHeight + 8

            RowLayout {
                id: leftRow
                anchors.centerIn: parent
                spacing: 8

                // keyboard toggle switch
                Rectangle {
                    width: 44; height: 18; radius: 9
                    color: root.kbEnabled ? Theme.waveAqua2 : Theme.sumiInk6
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 14; height: 14; radius: 7
                        color: Theme.fujiWhite
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.kbEnabled ? parent.width - width - 2 : 2
                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: kbToggleProc.running = true
                    }
                }

                Text {
                    text: root.kbEnabled ? "KB on" : "KB off"
                    color: root.kbEnabled ? Theme.waveAqua2 : Theme.fujiGray
                    font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                }

                Rectangle { width: 1; height: 14; color: Theme.sumiInk6 }

                ClickableItem {
                    id: clockItem
                    text: Qt.formatDateTime(new Date(), "ddd dd/MM  HH:mm")
                    textColor: Theme.oldWhite

                    Timer {
                        interval: 1000; running: true; repeat: true
                        onTriggered: clockItem.text = Qt.formatDateTime(new Date(), "ddd dd/MM  HH:mm")
                    }

                    onClicked: {
                        closeAll()
                        calPopup.toggle(root, clockItem.mapToItem(null, 0, 0).x, root.height + 4)
                    }
                }
            }
        }

        // ── CENTER pill ──────────────────────────────────────────────
        Rectangle {
            anchors.centerIn: parent
            color: "#e02A2A37"
            radius: 11
            implicitWidth:  centerRow.implicitWidth + 16
            implicitHeight: centerRow.implicitHeight + 8

            RowLayout {
                id: centerRow
                anchors.centerIn: parent
                spacing: 4

                Repeater {
                    model: 9

                    ClickableItem {
                        property bool isActive: Hyprland.focusedWorkspace?.id === (index + 1)
                        property var  ws:       Hyprland.workspaces.values.find(w => w.id === index + 1)

                        text: String(index + 1)
                        bold: isActive
                        textColor: isActive ? Theme.fujiWhite
                                            : ws ? Theme.oldWhite : Theme.fujiGray

                        onClicked: Hyprland.dispatch("workspace " + (index + 1))
                    }
                }
            }
        }

        // ── RIGHT pill ───────────────────────────────────────────────
        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            color: "#e02A2A37"
            radius: 11
            implicitWidth:  rightRow.implicitWidth + 16
            implicitHeight: rightRow.implicitHeight + 8

            RowLayout {
                id: rightRow
                anchors.centerIn: parent
                spacing: 6

                // brightness
                ClickableItem {
                    id: brightItem
                    text: "☀ " + root.brightness + "%"
                    textColor: Theme.carpYellow
                    onClicked: {
                        closeAll()
                        brightPanel.toggle(root, brightItem.mapToItem(null, 0, 0).x, root.height + 4)
                    }
                }

                Rectangle { width: 1; height: 14; color: Theme.sumiInk6 }

                // volume
                ClickableItem {
                    id: audioItem
                    text: root.volumeIcon() + " " + (root.muted ? "–" : root.volume + "%")
                    textColor: root.muted ? Theme.fujiGray : Theme.springBlue
                    onClicked: {
                        closeAll()
                        audioPanel.toggle(root, audioItem.mapToItem(null, 0, 0).x, root.height + 4)
                    }
                }

                Rectangle { width: 1; height: 14; color: Theme.sumiInk6 }

                // network
                ClickableItem {
                    id: netItem
                    text: root.networkIcon() + " " +
                          (root.networkSSID !== ""
                           ? (root.networkSSID.length > 10
                              ? root.networkSSID.substring(0, 10) + "…"
                              : root.networkSSID)
                           : "off")
                    textColor: root.networkSSID !== "" ? Theme.springGreen : Theme.fujiGray
                    onClicked: {
                        closeAll()
                        netPanel.toggle(root, netItem.mapToItem(null, 0, 0).x, root.height + 4)
                    }
                }

                Rectangle { width: 1; height: 14; color: Theme.sumiInk6 }

                // battery
                ClickableItem {
                    text: root.batteryIcon() + " " + root.battery + "%"
                    textColor: root.battery < 20 ? Theme.autumnRed
                                                 : root.battery < 40 ? Theme.roninYellow
                                                                      : Theme.oldWhite
                    clickable: false
                }

                Rectangle { width: 1; height: 14; color: Theme.sumiInk6 }

                // power profile – icon only, tooltip on hover
                ClickableItem {
                    id: powerItem
                    text: root.profileIcon()
                    tooltipText: root.powerProfile
                    textColor: root.powerProfile === "performance" ? Theme.carpYellow
                             : root.powerProfile === "power-saver" ? Theme.springGreen
                             : Theme.oldWhite
                    onClicked: {
                        closeAll()
                        powerPanel.toggle(root, powerItem.mapToItem(null, 0, 0).x, root.height + 4)
                    }
                }

                Rectangle { width: 1; height: 14; color: Theme.sumiInk6 }

                // power / shutdown
                ClickableItem {
                    text: "⏻"
                    textColor: Theme.waveRed
                    onClicked: {
                        closeAll()
                        powerPanel.toggle(root, powerItem.mapToItem(null, 0, 0).x, root.height + 4)
                    }
                }
            }
        }
    }
}
