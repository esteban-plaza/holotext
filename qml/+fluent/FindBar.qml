import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.FluentWinUI3
import QtQuick.Effects
import Holotext

// Floating find flyout over the document.
Rectangle {
    id: root

    property string countText: ""
    property alias text: field.text
    // Spoken form of countText: "3 of 12 matches" or "No matches"
    readonly property string countSpeech: {
        const m = /^(\d+)\/(\d+)$/.exec(root.countText);
        if (m)
            return m[1] + " of " + m[2] + " matches";
        return root.countText === "" ? "" : "No matches";
    }

    signal search(string text, bool backward)
    signal closed

    color: Theme.fFlyout
    border.width: 1
    border.color: Theme.fControlStroke
    radius: 8
    implicitWidth: row.implicitWidth + 16
    height: 48
    visible: false

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 1.0
        shadowVerticalOffset: 8
        shadowColor: "#40000000"
    }

    function openBar() {
        visible = true;
        field.forceActiveFocus();
        field.selectAll();
        if (field.text)
            search(field.text, false);
    }

    function closeBar() {
        visible = false;
        countText = "";
        closed();
    }

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        TextField {
            id: field
            Layout.preferredWidth: 260
            placeholderText: "Find in document"
            font.family: Theme.fFont
            font.pixelSize: 14
            Accessible.role: Accessible.EditableText
            Accessible.name: "Find in document"

            onTextChanged: root.search(text, false)
            Keys.onReturnPressed: function (event) {
                root.search(text, (event.modifiers & Qt.ShiftModifier) !== 0);
            }
            Keys.onEnterPressed: function (event) {
                root.search(text, (event.modifiers & Qt.ShiftModifier) !== 0);
            }
            Keys.onEscapePressed: root.closeBar()
        }

        Text {
            Layout.preferredWidth: 64
            text: root.countText
            color: Theme.fTextSecondary
            font.family: Theme.fFont
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
            Accessible.role: Accessible.StaticText
            Accessible.name: root.countSpeech
        }

        IconButton {
            iconName: "up"
            iconSize: 14
            implicitWidth: 32
            implicitHeight: 32
            tip: "Previous (" + Core.nativeShortcut("Shift+Enter") + ")"
            accessibleName: "Previous match"
            onClicked: root.search(field.text, true)
        }
        IconButton {
            iconName: "down"
            iconSize: 14
            implicitWidth: 32
            implicitHeight: 32
            tip: "Next (" + Core.nativeShortcut("Enter") + ")"
            accessibleName: "Next match"
            onClicked: root.search(field.text, false)
        }
        IconButton {
            iconName: "close"
            iconSize: 14
            implicitWidth: 32
            implicitHeight: 32
            tip: "Close (" + Core.nativeShortcut("Esc") + ")"
            accessibleName: "Close find bar"
            onClicked: root.closeBar()
        }
    }
}
