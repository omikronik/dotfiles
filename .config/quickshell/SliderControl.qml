import QtQuick

Item {
    id: root

    property real value: 0.5   // 0.0 – 1.0
    property color fillColor: Theme.crystalBlue
    property real minValue: 0.0
    property real maxValue: 1.0

    signal released()

    implicitHeight: 20

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Theme.sumiInk6

        Rectangle {
            width: ((root.value - root.minValue) / (root.maxValue - root.minValue)) * parent.width
            height: parent.height
            radius: 2
            color: root.fillColor
        }
    }

    Rectangle {
        id: handle
        width: 14; height: 14; radius: 7
        color: Theme.fujiWhite
        border.color: root.fillColor
        border.width: 1
        anchors.verticalCenter: parent.verticalCenter
        x: ((root.value - root.minValue) / (root.maxValue - root.minValue)) * (root.width - width)
    }

    MouseArea {
        anchors.fill: parent

        function calc(mx) {
            var ratio = Math.max(0, Math.min(1, mx / (root.width - handle.width)))
            return root.minValue + ratio * (root.maxValue - root.minValue)
        }

        onPressed:          mouse => { root.value = calc(mouse.x) }
        onPositionChanged:  mouse => { if (pressed) root.value = calc(mouse.x) }
        onReleased:         root.released()
    }
}
