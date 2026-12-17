import QtQuick
import QtQuick.Controls.FluentWinUI3
import Holotext

// WinUI "subtle" AppBarButton: icon only, fill on hover and press.
AbstractButton {
    id: root

    property string iconName
    property string tip
    // Spoken name; when empty, the name is the tip without its "(shortcut)" part.
    property string accessibleName: ""
    property real iconSize: 16
    property color iconColor: Theme.fText

    implicitWidth: 40
    implicitHeight: 36
    padding: 0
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
        radius: 4
        color: root.down ? Theme.fSubtlePressed : (root.checked || root.hovered) ? Theme.fSubtle : "transparent"
        Behavior on color {
            ColorAnimation {
                duration: Theme.reduceMotion ? 0 : 83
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

    // WinUI focus visual: 2px outer stroke plus 1px inner stroke.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        visible: root.visualFocus
        radius: 6
        color: "transparent"
        border.width: 2
        border.color: Theme.fText
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        visible: root.visualFocus
        radius: 3
        color: "transparent"
        border.width: 1
        border.color: Theme.fSolidBase
    }

    ToolTip.visible: hovered && tip !== ""
    ToolTip.text: tip
    ToolTip.delay: 800
}
