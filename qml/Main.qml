import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import QtWebEngine
import QtWebChannel
import Holotext

ApplicationWindow {
    id: win

    required property string startFile
    required property string startTheme

    width: 1280
    height: 860
    minimumWidth: 640
    minimumHeight: 420
    visible: true
    title: doc.hasDocument ? doc.fileName + " — holotext" : "holotext"
    color: Theme.windowBg

    property bool pageReady: false
    property var pending: null
    property string pdfRestoreTheme: ""

    // Same object as `settings`, reachable where the id is shadowed (WebEngineView.settings).
    readonly property var prefs: settings

    Settings {
        id: settings
        property string theme: "dark"
        property bool sidebarOpen: false
        property real zoom: 1.0
        property alias winX: win.x
        property alias winY: win.y
        property alias winWidth: win.width
        property alias winHeight: win.height
    }

    Connections {
        target: Theme
        function onDarkChanged() { Core.setWindowDark(win, Theme.dark); }
    }

    Binding {
        target: Theme
        property: "name"
        value: settings.theme
    }

    Document {
        id: doc
    }

    Bridge {
        id: bridge
        WebChannel.id: "bridge"
    }

    Component.onCompleted: {
        Core.setWindowDark(win, Theme.dark);
        if (startTheme)
            settings.theme = startTheme;
        if (startFile)
            openPath(startFile);
    }

    // ── JS and window helpers ──

    function str(v) {
        return JSON.stringify(v);
    }

    function js(code) {
        if (pageReady)
            web.runJavaScript(code);
    }

    // Wayland: redraw the page after the window comes back (workspace switch, focus, resize, overlays).
    Timer {
        id: repaintTimer
        interval: 60
        property int left: 0
        onTriggered: {
            js("holotext.repaint()");
            if (--left > 0)
                start();
        }
    }
    function kickRepaint() {
        repaintTimer.left = 4;
        repaintTimer.restart();
    }
    onActiveChanged: kickRepaint()
    onVisibilityChanged: kickRepaint()
    onWidthChanged: kickRepaint()
    onHeightChanged: kickRepaint()

    function toast(msg) {
        js("holotext.toast(" + str(msg) + ")");
    }

    function showWelcome() {
        js("holotext.showWelcome(" + str(doc.recents) + ", " + str(Core.platformMac) + ")");
    }

    function openPath(p) {
        const s = String(p);
        if (!pageReady) {
            pending = {
                path: s,
                fragment: ""
            };
            return;
        }
        doc.open(s, "");
    }

    function handleLink(href) {
        const a = doc.route(href);
        if (a.kind === "scroll")
            js("holotext.scrollToHeading(" + str(a.fragment) + ")");
        else if (a.kind === "open")
            doc.open(a.path, a.fragment);
        else if (a.kind === "error")
            toast(a.message);
        else if (a.kind === "external")
            Qt.openUrlExternally(href);
    }

    function zoom(direction) {
        settings.zoom = Core.nextZoom(web.zoomFactor, direction);
    }

    function toggleTheme() {
        settings.theme = settings.theme === "dark" ? "light" : "dark";
        js("holotext.setTheme(" + str(settings.theme) + ", true)");
    }

    function toggleSidebar() {
        settings.sidebarOpen = !settings.sidebarOpen;
    }

    function closeDocument() {
        doc.close();
    }

    function openFind() {
        findBar.openBar();
    }

    function exportPdf() {
        if (!doc.hasDocument) {
            toast("Open a document first");
            return;
        }
        pdfDialog.selectedFile = Core.fromLocalFile(Core.withSuffix(doc.path, "pdf"));
        pdfDialog.open();
    }

    // ── Layout ──

    // macOS glass: one tint layer for the whole window, title bar strip included, so the
    // sidebar and the top bar continue seamlessly up to the window edge.
    background: Item {
        visible: Theme.glass
        Rectangle {
            id: sidebarTint
            width: sidebar.width
            height: parent.height
            color: Theme.sidebarBg
        }
        Rectangle {
            x: sidebarTint.width
            width: parent.width - x
            height: parent.height
            color: Theme.chromeBg
        }
        Rectangle {
            x: sidebarTint.width - 1
            width: 1
            height: parent.height
            visible: sidebarTint.width > 0
            color: Theme.border
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Sidebar {
            id: sidebar
            Layout.fillHeight: true
            Layout.preferredWidth: settings.sidebarOpen ? 280 : 0
            Behavior on Layout.preferredWidth {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }

            topInset: 0
            files: doc.files
            folderName: doc.folderName
            live: doc.hasDocument

            onHeadingClicked: id => win.js("holotext.scrollToHeading(" + win.str(id) + ")")
            onFileClicked: p => win.openPath(p)
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            TopBar {
                id: topBar
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight

                title: doc.hasDocument ? doc.fileName : "Welcome"
                subtitle: doc.hasDocument ? doc.dirLabel : "Open a Markdown file to get started"
                zoomPercent: Math.round(web.zoomFactor * 100)
                sidebarOpen: settings.sidebarOpen
                leadingInset: 0

                onToggleSidebar: win.toggleSidebar()
                onHome: win.closeDocument()
                onFind: win.openFind()
                onZoomOut: win.zoom(-1)
                onZoomReset: win.zoom(0)
                onZoomIn: win.zoom(1)
                onReload: doc.reload(true)
                onExportPdf: win.exportPdf()
                onToggleTheme: win.toggleTheme()
                onOpenFile: openDialog.open()
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                WebEngineView {
                    id: web
                    anchors.fill: parent

                    url: Core.webIndexUrl
                    zoomFactor: win.prefs.zoom
                    backgroundColor: Theme.glass ? "transparent" : Theme.bg
                    settings.localContentCanAccessFileUrls: true
                    settings.localContentCanAccessRemoteUrls: true
                    settings.javascriptCanAccessClipboard: true
                    webChannel: WebChannel {
                        registeredObjects: [bridge]
                    }

                    onNavigationRequested: function (request) {
                        if (!request.isMainFrame)
                            return;
                        if (request.url.toString() === Core.webIndexUrl.toString())
                            return;
                        request.reject();
                        win.handleLink(request.url.toString());
                    }
                    onContextMenuRequested: function (request) {
                        request.accepted = true;
                    }
                    onJavaScriptConsoleMessage: function (level, message, line, source) {
                        if (level === WebEngineView.ErrorMessageLevel)
                            console.warn("[js]", source + ":" + line, message);
                    }
                    onFindTextFinished: function (result) {
                        if (!findBar.text)
                            return;
                        findBar.countText = result.numberOfMatches ? result.activeMatch + "/" + result.numberOfMatches : "No results";
                    }
                    onPdfPrintingFinished: function (filePath, success) {
                        if (win.pdfRestoreTheme === "dark")
                            win.js("holotext.setTheme('dark', true)");
                        win.pdfRestoreTheme = "";
                        win.toast(success ? "Exported " + filePath.split("/").pop() : "PDF export failed");
                    }
                }

                FindBar {
                    id: findBar
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 14
                    anchors.rightMargin: 24

                    onSearch: (text, backward) => web.findText(text, backward ? WebEngineView.FindBackward : 0)
                    onClosed: web.findText("")
                }
            }
        }
    }

    // ── Bridge from the web page ──

    Connections {
        target: bridge

        function onReady() {
            win.pageReady = true;
            win.js("holotext.setTheme(" + win.str(settings.theme) + ", false)");
            if (win.pending) {
                const p = win.pending;
                win.pending = null;
                doc.open(p.path, p.fragment);
            } else if (doc.hasDocument) {
                doc.reload(false);
            } else {
                win.showWelcome();
            }
        }

        function onOutline(heads) {
            const depths = Core.outlineDepths(heads.map(h => h.level));
            sidebar.outline = heads.map((h, i) => ({
                        text: h.text,
                        id: h.id,
                        depth: depths[i]
                    }));
        }

        function onStats(s) {
            sidebar.stats = s;
        }

        function onActive(id) {
            sidebar.activeId = id;
        }

        function onLink(href) {
            win.handleLink(href);
        }

        function onOpenRequested() {
            openDialog.open();
        }

        function onPathRequested(p) {
            win.openPath(p);
        }

        function onSampleRequested() {
            win.openPath(doc.showcasePath);
        }
    }

    // ── Document signals ──

    Connections {
        target: doc

        function onLoaded(text, baseUrl, keepScroll, fragment) {
            win.js("holotext.render(" + win.str(text) + ", " + win.str(baseUrl) + ", " + win.str(keepScroll) + ")");
            if (!keepScroll)
                sidebar.liveText = "Live · watching for changes";
            if (fragment) {
                scrollTimer.fragment = fragment;
                scrollTimer.restart();
            }
        }

        function onReloaded() {
            sidebar.liveText = "Live · reloaded just now";
            liveTimer.restart();
        }

        function onError(message) {
            win.toast(message);
        }

        function onClosed() {
            sidebar.outline = [];
            sidebar.stats = ({});
            sidebar.activeId = "";
            sidebar.liveText = "No document";
            win.showWelcome();
        }
    }

    Timer {
        id: scrollTimer
        interval: 250
        property string fragment
        onTriggered: win.js("holotext.scrollToHeading(" + win.str(fragment) + ")")
    }

    Timer {
        id: liveTimer
        interval: 2500
        onTriggered: {
            if (doc.hasDocument)
                sidebar.liveText = "Live · watching for changes";
        }
    }

    Timer {
        id: pdfTimer
        interval: 900
        property string path
        onTriggered: web.printToPdf(path, WebEngineView.A4, WebEngineView.Portrait)
    }

    // ── Dialogs ──

    FileDialog {
        id: openDialog
        title: "Open Markdown"
        nameFilters: ["Markdown (*.md *.markdown *.mdown *.mkd *.mkdn *.mdx)", "Text (*.txt)", "All files (*)"]
        currentFolder: doc.hasDocument ? Core.fromLocalFile(doc.path.substring(0, doc.path.lastIndexOf("/"))) : StandardPaths.writableLocation(StandardPaths.HomeLocation)
        onAccepted: win.openPath(selectedFile.toString())
    }

    FileDialog {
        id: pdfDialog
        fileMode: FileDialog.SaveFile
        title: "Export to PDF"
        nameFilters: ["PDF (*.pdf)"]
        defaultSuffix: "pdf"
        onAccepted: {
            win.pdfRestoreTheme = settings.theme;
            pdfTimer.path = Core.toLocalFile(selectedFile);
            win.js("holotext.setTheme('light', true)");
            pdfTimer.restart();
        }
    }

    // ── Shortcuts ──

    Shortcut {
        sequence: "Ctrl+O"
        context: Qt.WindowShortcut
        onActivated: openDialog.open()
    }
    Shortcut {
        sequences: ["Ctrl+R", "F5"]
        context: Qt.WindowShortcut
        onActivated: doc.reload(true)
    }
    Shortcut {
        sequences: ["Ctrl+F", "/"]
        context: Qt.WindowShortcut
        onActivated: win.openFind()
    }
    Shortcut {
        sequence: "F3"
        context: Qt.WindowShortcut
        onActivated: if (findBar.visible)
            findBar.search(findBar.text, false)
    }
    Shortcut {
        sequence: "Shift+F3"
        context: Qt.WindowShortcut
        onActivated: if (findBar.visible)
            findBar.search(findBar.text, true)
    }
    Shortcut {
        sequence: "Ctrl+T"
        context: Qt.WindowShortcut
        onActivated: win.toggleTheme()
    }
    Shortcut {
        sequence: "Ctrl+B"
        context: Qt.WindowShortcut
        onActivated: win.toggleSidebar()
    }
    Shortcut {
        sequences: ["Ctrl++", "Ctrl+="]
        context: Qt.WindowShortcut
        onActivated: win.zoom(1)
    }
    Shortcut {
        sequence: "Ctrl+-"
        context: Qt.WindowShortcut
        onActivated: win.zoom(-1)
    }
    Shortcut {
        sequence: "Ctrl+0"
        context: Qt.WindowShortcut
        onActivated: win.zoom(0)
    }
    Shortcut {
        sequence: "Ctrl+P"
        context: Qt.WindowShortcut
        onActivated: win.exportPdf()
    }
    Shortcut {
        sequence: "Ctrl+W"
        context: Qt.WindowShortcut
        onActivated: win.closeDocument()
    }
    Shortcut {
        sequence: "Ctrl+Q"
        context: Qt.WindowShortcut
        onActivated: Qt.quit()
    }
    Shortcut {
        sequence: "F11"
        context: Qt.WindowShortcut
        onActivated: win.visibility = (win.visibility === Window.FullScreen) ? Window.Windowed : Window.FullScreen
    }
}
