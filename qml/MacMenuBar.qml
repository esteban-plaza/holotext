import QtQuick
import Qt.labs.platform as Platform
import Holotext

// The macOS menu bar. Apple's guidelines ask for every toolbar command to be in the menu bar too: that is where
// people look for commands and their shortcuts, and where VoiceOver and Full Keyboard Access reach them.
// Only created on macOS (see Main.qml); while it exists, Main.qml's Shortcuts drop the keys these items own,
// because the same key in a menu and in a Shortcut would fire twice or not at all.
Platform.MenuBar {
    id: root

    required property var win

    Platform.Menu {
        title: qsTr("File")

        Platform.MenuItem {
            text: qsTr("Open…")
            shortcut: StandardKey.Open
            onTriggered: root.win.openFile()
        }
        Platform.MenuItem {
            text: qsTr("Close Document")
            shortcut: "Ctrl+W"
            enabled: root.win.hasDocument
            onTriggered: root.win.goHome()
        }
        Platform.MenuSeparator {}
        Platform.MenuItem {
            text: qsTr("Reload")
            shortcut: "Ctrl+R"
            enabled: root.win.hasDocument
            onTriggered: root.win.reload()
        }
        Platform.MenuItem {
            text: qsTr("Export as PDF…")
            shortcut: "Ctrl+P"
            enabled: root.win.hasDocument && !root.win.pdfMode
            onTriggered: root.win.exportPdf()
        }
        Platform.MenuItem {
            text: qsTr("Quit Holotext")
            role: Platform.MenuItem.QuitRole
            shortcut: StandardKey.Quit
            onTriggered: Qt.quit()
        }
    }

    Platform.Menu {
        title: qsTr("Edit")

        Platform.MenuItem {
            text: qsTr("Find…")
            shortcut: "Ctrl+F"
            enabled: root.win.hasDocument
            onTriggered: root.win.openFind()
        }
        Platform.MenuItem {
            text: qsTr("Find Next")
            shortcut: "Ctrl+G"
            enabled: root.win.findOpen
            onTriggered: root.win.findAgain(false)
        }
        Platform.MenuItem {
            text: qsTr("Find Previous")
            shortcut: "Ctrl+Shift+G"
            enabled: root.win.findOpen
            onTriggered: root.win.findAgain(true)
        }
    }

    Platform.Menu {
        title: qsTr("View")

        Platform.MenuItem {
            text: root.win.sidebarOpen ? qsTr("Hide Sidebar") : qsTr("Show Sidebar")
            shortcut: "Ctrl+B"
            onTriggered: root.win.toggleSidebar()
        }
        Platform.MenuSeparator {}
        Platform.MenuItem {
            text: qsTr("Actual Size")
            shortcut: "Ctrl+0"
            onTriggered: root.win.zoom(0)
        }
        Platform.MenuItem {
            text: qsTr("Zoom In")
            shortcut: "Ctrl++"
            onTriggered: root.win.zoom(1)
        }
        Platform.MenuItem {
            text: qsTr("Zoom Out")
            shortcut: "Ctrl+-"
            onTriggered: root.win.zoom(-1)
        }
        Platform.MenuSeparator {}
        Platform.MenuItem {
            text: Theme.dark ? qsTr("Use Light Theme") : qsTr("Use Dark Theme")
            shortcut: "Ctrl+T"
            onTriggered: root.win.toggleTheme()
        }
        // macOS adds Enter Full Screen (⌃⌘F) to the View menu itself.
    }

    Platform.Menu {
        title: qsTr("Go")

        Platform.MenuItem {
            text: qsTr("Back")
            shortcut: "Ctrl+["
            enabled: root.win.canBack
            onTriggered: root.win.goBack()
        }
        Platform.MenuItem {
            text: qsTr("Forward")
            shortcut: "Ctrl+]"
            enabled: root.win.canForward
            onTriggered: root.win.goForward()
        }
        Platform.MenuSeparator {}
        Platform.MenuItem {
            text: qsTr("Back to Top")
            shortcut: "Ctrl+Up"
            enabled: root.win.hasDocument
            onTriggered: root.win.scrollToTop()
        }
        Platform.MenuItem {
            text: qsTr("Start Page")
            shortcut: "Ctrl+Shift+H"
            onTriggered: root.win.goHome()
        }
    }

    Platform.Menu {
        title: qsTr("Window")

        Platform.MenuItem {
            text: qsTr("Minimize")
            shortcut: "Ctrl+M"
            onTriggered: root.win.showMinimized()
        }
        Platform.MenuItem {
            text: qsTr("Zoom")
            onTriggered: root.win.visibility === Window.Maximized ? root.win.showNormal() : root.win.showMaximized()
        }
    }

    Platform.Menu {
        title: qsTr("Help")

        Platform.MenuItem {
            text: qsTr("Holotext Showcase")
            onTriggered: root.win.openPath(Core.showcasePath)
        }
        Platform.MenuItem {
            text: qsTr("Holotext on GitHub")
            onTriggered: Qt.openUrlExternally("https://github.com/esteban-plaza/holotext")
        }
    }
}
