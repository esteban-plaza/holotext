import QtQuick
import QtQuick.Controls.FluentWinUI3
import Holotext

// WinUI "subtle" AppBarButton: icon only, fill on hover and press.
AbstractButton {
    id: root

    property string iconName
    property string tip
    property real iconSize: 16
    property color iconColor: Theme.fText

    implicitWidth: 40
    implicitHeight: 36
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.NoFocus

    background: Rectangle {
        radius: 4
        color: root.down ? Theme.fSubtlePressed : (root.checked || root.hovered) ? Theme.fSubtle : "transparent"
        Behavior on color {
            ColorAnimation {
                duration: 83
                easing.type: Easing.OutCubic
            }
        }
    }

    contentItem: Item {
        Icon {
            anchors.centerIn: parent
            name: root.iconName
            size: root.iconSize
            color: root.down ? Theme.fTextSecondary : root.iconColor
        }
    }

    ToolTip.visible: hovered && tip !== ""
    ToolTip.text: tip
    ToolTip.delay: 800
}
