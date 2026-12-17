import QtQuick
import QtQuick.Controls.Basic
import Holotext

// Square icon-only button used across the top bar and find bar.
AbstractButton {
    id: root

    property string iconName
    property string tip
    // Spoken name; when empty, the name is the tip without its "(shortcut)" part.
    property string accessibleName: ""
    property real iconSize: 18
    property color iconColor: Theme.text

    implicitWidth: 34
    implicitHeight: 34
    padding: 8
    hoverEnabled: true
    focusPolicy: Qt.TabFocus

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName !== "" ? root.accessibleName : root.tip.replace(/\s*\(.*\)\s*$/, "")
    Accessible.description: root.tip
    Accessible.onPressAction: root.clicked()
    Accessible.checkable: root.checkable
    Accessible.checked: root.checked

    Keys.onReturnPressed: root.click()
    Keys.onEnterPressed: root.click()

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

    // Keyboard focus ring, drawn just outside the button.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        visible: root.visualFocus
        radius: 10
        color: "transparent"
        border.width: 2
        border.color: Theme.focusRing
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    ToolTip.visible: hovered && tip !== ""
    ToolTip.text: tip
    ToolTip.delay: 600
}
