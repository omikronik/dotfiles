import Quickshell
import Quickshell.Wayland
import QtQuick

PopupWindow {
    id: popup

    implicitWidth:  240
    implicitHeight: 258
    color: "transparent"
    visible: false

    mask: Region { item: bg }

    anchor {
        window: null
        rect.x: 0; rect.y: 0
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    }

    function toggle(parentWindow, xPos, yPos) {
        if (visible) { visible = false; return }
        anchor.window = parentWindow
        anchor.rect.x = xPos
        anchor.rect.y = yPos
        cal.today = new Date()
        cal.viewMonth = cal.today.getMonth()
        cal.viewYear  = cal.today.getFullYear()
        visible = true
    }

    function close() { visible = false }

    Rectangle {
        id: bg
        anchors.fill: parent
        color: "#dd1F1F28"
        radius: 12
        border.color: Theme.sumiInk6
        border.width: 1

        MiniCalendar {
            id: cal
            anchors { fill: parent; margins: 8 }
        }
    }
}
