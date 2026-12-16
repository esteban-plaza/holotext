import QtQuick
import QtQuick.Controls.Basic
import Holotext

// Square icon-only button used across the top bar and find bar.
AbstractButton {
    id: root

    property string iconName
    property string tip
    property real iconSize: 18
    property color iconColor: Theme.text

    implicitWidth: 34
    implicitHeight: 34
    padding: 8
    hoverEnabled: true
    focusPolicy: Qt.NoFocus

    background: Rectangle {
        radius: 8
        color: root.down ? Theme.accentSoft : root.checked ? Theme.accentSoft : root.hovered ? Theme.hover : "transparent"
        border.width: 1
        border.color: (root.hovered && !root.checked) ? Theme.border : "transparent"
    }

    contentItem: Icon {
        name: root.iconName
        size: root.iconSize
        color: root.iconColor
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    ToolTip.visible: hovered && tip !== ""
    ToolTip.text: tip
    ToolTip.delay: 600
}
