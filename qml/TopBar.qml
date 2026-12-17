import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Holotext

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

    implicitHeight: 56
    color: Theme.glass ? "transparent" : Theme.bg

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.border
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12 + root.leadingInset
        anchors.rightMargin: 14
        spacing: 4

        IconButton {
            iconName: "sidebar"
            checkable: true
            checked: root.sidebarOpen
            tip: "Toggle sidebar (" + Core.nativeShortcut("Ctrl+B") + ")"
            onClicked: root.toggleSidebar()
        }
        IconButton {
            iconName: "back"
            enabled: root.canBack
            opacity: enabled ? 1 : 0.35
            tip: (root.backTip || "Back") + " (" + Core.nativeShortcut(Core.platformMac ? "Ctrl+[" : "Alt+Left") + ")"
            Accessible.ignored: false
            onClicked: root.goBack()
        }
        IconButton {
            iconName: "forward"
            enabled: root.canForward
            opacity: enabled ? 1 : 0.35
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

            Label {
                Layout.fillWidth: true
                text: root.title
                color: Theme.textStrong
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Accessible.role: Accessible.Heading
            }
            Label {
                Layout.fillWidth: true
                text: root.subtitle
                color: Theme.muted
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }

        IconButton {
            iconName: "search"
            tip: "Find (" + Core.nativeShortcut("Ctrl+F") + ")"
            onClicked: root.find()
        }

        Item {
            Layout.preferredWidth: 13
            Layout.preferredHeight: 20
            Rectangle {
                anchors.centerIn: parent
                width: 1
                height: 20
                color: Theme.border
            }
        }

        IconButton {
            iconName: "zoom_out"
            tip: "Zoom out (" + Core.nativeShortcut("Ctrl+-") + ")"
            onClicked: root.zoomOut()
        }
        AbstractButton {
            id: zoomBtn
            Layout.preferredWidth: 44
            implicitHeight: 34
            padding: 0
            hoverEnabled: true
            focusPolicy: Qt.TabFocus
            contentItem: Label {
                text: root.zoomPercent + "%"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: zoomBtn.hovered ? Theme.textStrong : Theme.muted
            }
            Accessible.role: Accessible.Button
            Accessible.name: "Reset zoom, " + root.zoomPercent + " percent"
            Keys.onReturnPressed: zoomBtn.click()
            Keys.onEnterPressed: zoomBtn.click()
            onClicked: root.zoomReset()

            // Keyboard focus ring
            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                visible: zoomBtn.visualFocus
                radius: 10
                color: "transparent"
                border.width: 2
                border.color: Theme.focusRing
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }
            ToolTip.visible: hovered
            ToolTip.text: "Reset zoom (" + Core.nativeShortcut("Ctrl+0") + ")"
            ToolTip.delay: 600
        }
        IconButton {
            iconName: "zoom_in"
            tip: "Zoom in (" + Core.nativeShortcut("Ctrl++") + ")"
            onClicked: root.zoomIn()
        }

        Item {
            Layout.preferredWidth: 13
            Layout.preferredHeight: 20
            Rectangle {
                anchors.centerIn: parent
                width: 1
                height: 20
                color: Theme.border
            }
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
            tip: "Toggle theme (" + Core.nativeShortcut("Ctrl+T") + ")"
            onClicked: root.toggleTheme()
        }

        Item {
            Layout.preferredWidth: 6
            Layout.preferredHeight: 1
        }

        AbstractButton {
            id: openBtn
            padding: 7
            leftPadding: 14
            rightPadding: 14
            hoverEnabled: true
            focusPolicy: Qt.TabFocus
            opacity: hovered ? 0.92 : 1
            background: Rectangle {
                radius: 8
                // Darker stops than the accent colors so white text stays at 4.5:1 or better everywhere.
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: Theme.dark ? "#6d5dfc" : "#5b4be8"
                    }
                    GradientStop {
                        position: 1
                        color: "#0e7490"
                    }
                }
            }
            contentItem: Row {
                spacing: 6
                Icon {
                    name: "open"
                    size: 15
                    color: "white"
                }
                Label {
                    text: "Open"
                    color: "white"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
            Accessible.role: Accessible.Button
            Accessible.name: "Open file"
            Keys.onReturnPressed: openBtn.click()
            Keys.onEnterPressed: openBtn.click()
            onClicked: root.openFile()

            // Keyboard focus ring
            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                visible: openBtn.visualFocus
                radius: 11
                color: "transparent"
                border.width: 2
                border.color: Theme.focusRing
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }
            ToolTip.visible: hovered
            ToolTip.text: "Open file (" + Core.nativeShortcut("Ctrl+O") + ")"
            ToolTip.delay: 600
        }
    }
}
