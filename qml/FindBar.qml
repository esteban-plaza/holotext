import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Effects
import Holotext

// Floating find box shown over the document.
Rectangle {
    id: root

    property string countText: ""
    property alias text: field.text

    signal search(string text, bool backward)
    signal closed

    color: Theme.surface
    border.width: 1
    border.color: Theme.border
    radius: 12
    implicitWidth: row.implicitWidth + 18
    height: 44
    visible: false

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.8
        shadowVerticalOffset: 8
        shadowColor: "#5a000000"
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
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 6
        spacing: 4

        Icon {
            name: "search"
            size: 16
            color: Theme.muted
        }

        TextField {
            id: field
            Layout.preferredWidth: 220
            background: Item {}
            color: Theme.textStrong
            placeholderText: "Find in document"
            placeholderTextColor: Theme.muted
            font.pixelSize: 13
            selectionColor: Theme.accent
            selectedTextColor: "white"

            onTextChanged: root.search(text, false)
            Keys.onReturnPressed: function (event) {
                root.search(text, (event.modifiers & Qt.ShiftModifier) !== 0);
            }
            Keys.onEnterPressed: function (event) {
                root.search(text, (event.modifiers & Qt.ShiftModifier) !== 0);
            }
            Keys.onEscapePressed: root.closeBar()
        }

        Label {
            Layout.preferredWidth: 56
            text: root.countText
            color: Theme.muted
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
        }

        IconButton {
            iconName: "up"
            iconSize: 16
            implicitWidth: 30
            implicitHeight: 30
            tip: "Previous (Shift+Enter)"
            onClicked: root.search(field.text, true)
        }
        IconButton {
            iconName: "down"
            iconSize: 16
            implicitWidth: 30
            implicitHeight: 30
            tip: "Next (Enter)"
            onClicked: root.search(field.text, false)
        }
        IconButton {
            iconName: "close"
            iconSize: 16
            implicitWidth: 30
            implicitHeight: 30
            tip: "Close (Esc)"
            onClicked: root.closeBar()
        }
    }
}
