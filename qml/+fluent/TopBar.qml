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
            tip: "Toggle navigation (" + Core.nativeShortcut("Ctrl+B") + ")"
            onClicked: root.toggleSidebar()
        }
        IconButton {
            iconName: "back"
            enabled: root.canBack
            iconColor: enabled ? Theme.fText : Theme.fTextTertiary
            tip: (root.backTip || "Back") + " (" + Core.nativeShortcut(Core.platformMac ? "Ctrl+[" : "Alt+Left") + ")"
            Accessible.ignored: false
            onClicked: root.goBack()
        }
        IconButton {
            iconName: "forward"
            enabled: root.canForward
            iconColor: enabled ? Theme.fText : Theme.fTextTertiary
            tip: (root.forwardTip || "Forward") + " (" + Core.nativeShortcut(Core.platformMac ? "Ctrl+]" : "Alt+Right") + ")"
            Accessible.ignored: false
            onClicked: root.goForward()
        }
        IconButton {
            iconName: "home"
            tip: "Start page (" + Core.nativeShortcut("Ctrl+W") + ")"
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
                Accessible.role: Accessible.Heading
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
            tip: "Find (" + Core.nativeShortcut("Ctrl+F") + ")"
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
            tip: "Zoom out (" + Core.nativeShortcut("Ctrl+-") + ")"
            onClicked: root.zoomOut()
        }
        AbstractButton {
            id: zoomBtn
            Layout.preferredWidth: 52
            implicitHeight: 36
            padding: 0
            hoverEnabled: true
            focusPolicy: Qt.TabFocus
            background: Rectangle {
                radius: 4
                color: zoomBtn.down ? Theme.fSubtlePressed : zoomBtn.hovered ? Theme.fSubtle : "transparent"
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.reduceMotion ? 0 : 83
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
            Accessible.role: Accessible.Button
            Accessible.name: "Reset zoom, " + root.zoomPercent + " percent"
            Keys.onReturnPressed: zoomBtn.click()
            Keys.onEnterPressed: zoomBtn.click()
            onClicked: root.zoomReset()

            // WinUI focus visual: 2px outer stroke plus 1px inner stroke.
            Rectangle {
                anchors.fill: parent
                anchors.margins: -2
                visible: zoomBtn.visualFocus
                radius: 6
                color: "transparent"
                border.width: 2
                border.color: Theme.fText
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                visible: zoomBtn.visualFocus
                radius: 3
                color: "transparent"
                border.width: 1
                border.color: Theme.fSolidBase
            }

            ToolTip.visible: hovered
            ToolTip.text: "Reset zoom (" + Core.nativeShortcut("Ctrl+0") + ")"
            ToolTip.delay: 800
        }
        IconButton {
            iconName: "zoom_in"
            tip: "Zoom in (" + Core.nativeShortcut("Ctrl++") + ")"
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
            tip: "Reload (" + Core.nativeShortcut("Ctrl+R") + ")"
            onClicked: root.reload()
        }
        IconButton {
            iconName: "pdf"
            visible: root.canExport
            tip: "Export to PDF (" + Core.nativeShortcut("Ctrl+P") + ")"
            onClicked: root.exportPdf()
        }
        IconButton {
            iconName: Theme.dark ? "sun" : "moon"
            tip: "Switch theme (" + Core.nativeShortcut("Ctrl+T") + ")"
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
            focusPolicy: Qt.TabFocus
            Accessible.name: "Open file"
            Keys.onReturnPressed: openBtn.click()
            Keys.onEnterPressed: openBtn.click()
            onClicked: root.openFile()

            ToolTip.visible: hovered
            ToolTip.text: "Open file (" + Core.nativeShortcut("Ctrl+O") + ")"
            ToolTip.delay: 800
        }
    }
}
