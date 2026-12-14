import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    implicitWidth:  220
    implicitHeight: 248
    color: "transparent"
    visible: false

    mask: Region { item: bg }

    anchor {
        window: null
        rect.x: 0; rect.y: 0
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    }

    property string currentProfile: "balanced"

    Process {
        id: readProfile
        command: ["powerprofilesctl", "get"]
        running: true
        stdout: SplitParser {
            onRead: data => { if (data.trim()) popup.currentProfile = data.trim() }
        }
    }

    Process {
        id: setProfile
        property string profile: "balanced"
        command: ["powerprofilesctl", "set", profile]
        running: false
        onExited: readProfile.running = true
    }

    Process { id: doSleep;     command: ["systemctl", "suspend"];   running: false; onStarted: popup.close() }
    Process { id: doHibernate; command: ["systemctl", "hibernate"]; running: false; onStarted: popup.close() }
    Process { id: doReboot;    command: ["reboot"];                 running: false; onStarted: popup.close() }
    Process { id: doShutdown;  command: ["shutdown", "now"];        running: false; onStarted: popup.close() }

    function toggle(parentWindow, xPos, yPos) {
        if (visible) { visible = false; return }
        anchor.window = parentWindow
        anchor.rect.x = xPos
        anchor.rect.y = yPos
        readProfile.running = true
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
            anchors { fill: parent; margins: 10 }
            spacing: 5

            Text {
                text: "Power Profile"
                color: Theme.fujiGray
                font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
            }

            // ── profile rows ──────────────────────────────────────────
            Repeater {
                model: [
                    { profile: "performance", icon: "⚡", label: "Performance" },
                    { profile: "balanced",    icon: "⚖", label: "Balanced"    },
                    { profile: "power-saver", icon: "🌿", label: "Power saver" }
                ]

                Rectangle {
                    width: parent.width; height: 32; radius: 6
                    property bool active: popup.currentProfile === modelData.profile
                    color: active ? Theme.waveBlue2
                                  : (hov.containsMouse ? Theme.waveBlue1 : Theme.sumiInk4)
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        Text {
                            text: modelData.icon + "  " + modelData.label
                            color: parent.parent.active ? Theme.fujiWhite : Theme.oldWhite
                            font { pixelSize: Theme.fontSize; family: Theme.fontFamily }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            visible: parent.parent.active
                            text: "●"; color: Theme.springGreen
                            font { pixelSize: 8; family: Theme.fontFamily }
                        }
                    }

                    MouseArea {
                        id: hov; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            setProfile.profile = modelData.profile
                            setProfile.running = true
                        }
                    }
                }
            }

            // ── divider ───────────────────────────────────────────────
            Item { width: parent.width; height: 4 }
            Rectangle { width: parent.width; height: 1; color: Theme.sumiInk6 }
            Item { width: parent.width; height: 2 }

            Text {
                text: "Session"
                color: Theme.fujiGray
                font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
            }

            // ── action buttons ────────────────────────────────────────
            RowLayout {
                width: parent.width; spacing: 6

                Repeater {
                    model: [
                        { label: "Sleep",      accent: Theme.springBlue,  proc: "sleep"     },
                        { label: "Hibernate",  accent: Theme.oniViolet,   proc: "hibernate" }
                    ]
                    Rectangle {
                        Layout.fillWidth: true; height: 30; radius: 6
                        color: ah.containsMouse
                               ? Qt.rgba(modelData.accent.r, modelData.accent.g, modelData.accent.b, 0.25)
                               : Theme.sumiInk4
                        Behavior on color { ColorAnimation { duration: 100 } }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: ah.containsMouse ? modelData.accent : Theme.oldWhite
                            font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                        }
                        MouseArea {
                            id: ah; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.proc === "sleep")     doSleep.running     = true
                                else                                doHibernate.running = true
                            }
                        }
                    }
                }
            }

            RowLayout {
                width: parent.width; spacing: 6

                Repeater {
                    model: [
                        { label: "Reboot",   accent: Theme.roninYellow, proc: "reboot"   },
                        { label: "Shutdown", accent: Theme.autumnRed,   proc: "shutdown" }
                    ]
                    Rectangle {
                        Layout.fillWidth: true; height: 30; radius: 6
                        color: bh.containsMouse
                               ? Qt.rgba(modelData.accent.r, modelData.accent.g, modelData.accent.b, 0.25)
                               : Theme.sumiInk4
                        Behavior on color { ColorAnimation { duration: 100 } }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: bh.containsMouse ? modelData.accent : Theme.oldWhite
                            font { pixelSize: Theme.fontSize - 1; family: Theme.fontFamily }
                        }
                        MouseArea {
                            id: bh; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.proc === "reboot") doReboot.running   = true
                                else                             doShutdown.running = true
                            }
                        }
                    }
                }
            }
        }
    }
}
