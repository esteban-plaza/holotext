import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.FluentWinUI3
import Holotext

// WinUI CommandBar: subtle icon buttons, no bottom rule.
Rectangle {
    id: root

    property string title: "Welcome"
    property string subtitle: "Open a Markdown file to get started"
    property int zoomPercent: 100
    property bool sidebarOpen
    // left space reserved for macOS traffic lights
    property real leadingInset: 0
    property bool canBack: false
    property bool canForward: false
    property string backTip: ""        // e.g. "Back to notes.md"
    property string forwardTip: ""
    property bool canExport: true       // false for PDFs: hides the export button

    signal toggleSidebar
    signal home
    signal goBack
    signal goForward
    signal find
    signal zoomOut
    signal zoomReset
    signal zoomIn
    signal reload
    signal exportPdf
    signal toggleTheme
    signal openFile

    implicitHeight: 48
    color: Theme.glass ? "transparent" : Theme.fSolidBase

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8 + root.leadingInset
        anchors.rightMargin: 12
        spacing: 2

        IconButton {
            iconName: "sidebar"
            checkable: true
            checked: root.sidebarOpen
            tip: "Toggle navigation (Ctrl+B)"
            onClicked: root.toggleSidebar()
        }
        IconButton {
            iconName: "back"
            enabled: root.canBack
            iconColor: enabled ? Theme.fText : Theme.fTextTertiary
            tip: (root.backTip || "Back") + " (Alt+Left)"
            onClicked: root.goBack()
        }
        IconButton {
            iconName: "forward"
            enabled: root.canForward
            iconColor: enabled ? Theme.fText : Theme.fTextTertiary
            tip: (root.forwardTip || "Forward") + " (Alt+Right)"
            onClicked: root.goForward()
        }
        IconButton {
            iconName: "home"
            tip: "Start page (Ctrl+W)"
            onClicked: root.home()
        }

        Item {
            Layout.preferredWidth: 8
            Layout.preferredHeight: 1
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.title
                color: Theme.fText
                font.family: Theme.fFont
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: root.subtitle
                color: Theme.fTextSecondary
                font.family: Theme.fFont
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }

        IconButton {
            iconName: "search"
            tip: "Find (Ctrl+F)"
            onClicked: root.find()
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 20
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            color: Theme.fDivider
        }

        IconButton {
            iconName: "zoom_out"
            tip: "Zoom out (Ctrl+-)"
            onClicked: root.zoomOut()
        }
        AbstractButton {
            id: zoomBtn
            Layout.preferredWidth: 52
            implicitHeight: 36
            padding: 0
            hoverEnabled: true
            focusPolicy: Qt.NoFocus
            background: Rectangle {
                radius: 4
                color: zoomBtn.down ? Theme.fSubtlePressed : zoomBtn.hovered ? Theme.fSubtle : "transparent"
                Behavior on color {
                    ColorAnimation {
                        duration: 83
                        easing.type: Easing.OutCubic
                    }
                }
            }
            contentItem: Text {
                text: root.zoomPercent + "%"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.fFont
                font.pixelSize: 12
                color: Theme.fTextSecondary
            }
            onClicked: root.zoomReset()

            ToolTip.visible: hovered
            ToolTip.text: "Reset zoom (Ctrl+0)"
            ToolTip.delay: 800
        }
        IconButton {
            iconName: "zoom_in"
            tip: "Zoom in (Ctrl++)"
            onClicked: root.zoomIn()
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 20
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            color: Theme.fDivider
        }

        IconButton {
            iconName: "reload"
            tip: "Reload (Ctrl+R)"
            onClicked: root.reload()
        }
        IconButton {
            iconName: "pdf"
            visible: root.canExport
            tip: "Export to PDF (Ctrl+P)"
            onClicked: root.exportPdf()
        }
        IconButton {
            iconName: Theme.dark ? "sun" : "moon"
            tip: "Switch theme (Ctrl+T)"
            onClicked: root.toggleTheme()
        }

        Item {
            Layout.preferredWidth: 6
            Layout.preferredHeight: 1
        }

        Button {
            id: openBtn
            text: "Open"
            highlighted: true
            font.family: Theme.fFont
            implicitHeight: 32
            Layout.alignment: Qt.AlignVCenter
            focusPolicy: Qt.NoFocus
            onClicked: root.openFile()

            ToolTip.visible: hovered
            ToolTip.text: "Open file (Ctrl+O)"
            ToolTip.delay: 800
        }
    }
}
