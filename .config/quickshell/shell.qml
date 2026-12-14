import Quickshell
import Quickshell.Wayland
import QtQuick

ShellRoot {
    // Overlay declared first so bar surface sits above it in the compositor's z-order.
    // When any popup is open it covers the full screen and swallows the first outside click.
    PanelWindow {
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        visible: bar.anyPopupOpen
        exclusiveZone: -1

        MouseArea {
            anchors.fill: parent
            onClicked: bar.closeAll()
        }
    }

    Bar { id: bar }
}
