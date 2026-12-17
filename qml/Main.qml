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
    title: doc.hasDocument ? doc.fileName + " — Holotext" : "Holotext"
    color: Theme.windowBg

    property bool pageReady: false
    property var pending: null
    property string pdfRestoreTheme: ""
    readonly property bool pdfMode: doc.kind === "pdf"
    property var pendingRestore: null
    // State the macOS menu bar (MacMenuBar.qml) reads.
    readonly property bool hasDocument: doc.hasDocument
    readonly property bool findOpen: findBar.visible
    readonly property bool canBack: history.canBack
    readonly property bool canForward: history.canForward
    readonly property bool fullScreen: visibility === Window.FullScreen
    property alias sidebarOpen: settings.sidebarOpen
    // On macOS the menu bar owns the main shortcuts; the Shortcuts below keep only the extra keys there.
    readonly property bool menuKeys: Core.platformMac && Qt.platform.pluginName !== "offscreen"

    History {
        id: history
    }

    Connections {
        target: history
        function onSkipped(name) {
            win.toast("“" + name + "” is no longer available");
        }
    }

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

    Component {
        id: macMenuBar
        MacMenuBar {}
    }

    Component.onCompleted: {
        // No native menus without a real window system (offscreen CI runs).
        if (Core.platformMac && Qt.platform.pluginName !== "offscreen")
            macMenuBar.createObject(win, { win: win });
        Core.setWindowDark(win, Theme.dark);
        if (startTheme)
            settings.theme = startTheme;
        if (!startFile)
            history.visit("", {});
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
        navigate(s, "");
    }

    function navigate(path, fragment) {
        const local = Core.toLocalFile(path);
        if (doc.hasDocument && local === doc.path && !fragment)
            return; // already showing it
        pendingRestore = null;
        if (doc.open(path, fragment))
            history.visit(doc.path, fragment ? { anchor: fragment, offset: 0 } : {});
    }

    function anchorJump(id) { // in-page link: a history entry on the same document
        history.visit(doc.path, { anchor: id, offset: 0 });
        js("holotext.scrollToHeading(" + str(id) + ")");
    }

    function goHome() {
        if (!doc.hasDocument)
            return;
        doc.close();
        history.visit("", {});
    }

    function goBack() {
        showEntry(history.back());
    }

    function goForward() {
        showEntry(history.forward());
    }

    function showEntry(e) {
        if (!e || e.path === undefined)
            return;
        if (e.path === "") {
            doc.close();
            return;
        }
        if (e.path === doc.path) {
            restoreInPlace(e.state);
            return;
        }
        pendingRestore = e.state || null;
        doc.open(e.path, "");
    }

    function restoreInPlace(state) {
        if (pdfMode)
            pdfPane.restoreView(state || {});
        else
            js("holotext.restoreView(" + str(state || {}) + ")");
    }

    function handleLink(href) {
        const a = doc.route(href);
        if (a.kind === "scroll")
            anchorJump(a.fragment);
        else if (a.kind === "open")
            navigate(a.path, a.fragment);
        else if (a.kind === "error")
            toast(a.message);
        else if (a.kind === "external")
            Qt.openUrlExternally(href);
    }

    function zoom(direction) {
        if (pdfMode)
            pdfPane.zoomStep(direction);
        else
            settings.zoom = Core.nextZoom(web.zoomFactor, direction);
    }

    function toggleTheme() {
        settings.theme = settings.theme === "dark" ? "light" : "dark";
        js("holotext.setTheme(" + str(settings.theme) + ", true)");
    }

    function toggleSidebar() {
        settings.sidebarOpen = !settings.sidebarOpen;
    }

    function openFind() {
        findBar.openBar();
    }

    function findAgain(backward) {
        if (findBar.visible)
            findBar.search(findBar.text, backward);
    }

    function openFile() {
        openDialog.open();
    }

    function reload() {
        doc.reload(true);
    }

    function toggleFullScreen() {
        visibility = (visibility === Window.FullScreen) ? Window.Windowed : Window.FullScreen;
    }

    function scrollToTop() {
        if (pdfMode)
            pdfPane.restoreView({ page: 0 });
        else
            js("holotext.scrollToTop()");
    }

    function exportPdf() {
        if (pdfMode)
            return;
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

            tiles: win.pdfMode ? [{ value: pdfPane.pageCount, label: "Pages" }, { value: pdfPane.currentPage + 1, label: "Page" }] : null
            emptyOutlineText: win.pdfMode ? "This PDF has no outline." : "Headings of the open document\nwill appear here."

            onHeadingClicked: id => win.pdfMode ? pdfPane.goToOutline(id) : win.js("holotext.scrollToHeading(" + win.str(id) + ")")
            onFileClicked: p => win.openPath(p)
        }

        Binding {
            target: sidebar
            property: "activeId"
            value: pdfPane.activeOutlineId
            when: win.pdfMode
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
                subtitle: doc.hasDocument ? doc.dirLabel : "Open a Markdown or PDF file to get started"
                zoomPercent: win.pdfMode ? Math.round(pdfPane.zoom * 100) : Math.round(web.zoomFactor * 100)
                sidebarOpen: settings.sidebarOpen
                leadingInset: 0
                canBack: history.canBack
                canForward: history.canForward
                backTip: history.backLabel ? "Back to " + history.backLabel : ""
                forwardTip: history.forwardLabel ? "Forward to " + history.forwardLabel : ""
                canExport: !win.pdfMode

                onToggleSidebar: win.toggleSidebar()
                onGoBack: win.goBack()
                onGoForward: win.goForward()
                onHome: win.goHome()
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
                    visible: !win.pdfMode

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

                PdfPane {
                    id: pdfPane
                    anchors.fill: parent
                    visible: win.pdfMode
                    onViewChanged: if (win.pdfMode) history.setCurrentState(viewState())
                    onOutlineChanged: if (win.pdfMode) sidebar.outline = outline
                    onSearchResults: text => findBar.countText = text
                    onFailed: message => win.toast(message)
                }

                DropArea {
                    anchors.fill: parent
                    enabled: win.pdfMode
                    onDropped: drop => {
                        if (drop.hasUrls)
                            win.openPath(drop.urls[0].toString());
                    }
                }

                FindBar {
                    id: findBar
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 14
                    anchors.rightMargin: 24

                    onSearch: (text, backward) => win.pdfMode ? pdfPane.find(text, backward) : web.findText(text, backward ? WebEngineView.FindBackward : 0)
                    onClosed: win.pdfMode ? pdfPane.find("", false) : web.findText("")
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
                win.navigate(p.path, p.fragment);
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

        function onViewState(s) {
            if (!win.pdfMode && doc.hasDocument)
                history.setCurrentState(s);
        }

        function onAnchorRequested(id) {
            win.anchorJump(id);
        }
    }

    // ── Document signals ──

    Connections {
        target: doc

        function onLoaded(text, baseUrl, keepScroll, fragment) {
            win.js("holotext.render(" + win.str(text) + ", " + win.str(baseUrl) + ", " + win.str(keepScroll) + ", " + win.str(keepScroll ? null : win.pendingRestore) + ")");
            if (!keepScroll) {
                win.pendingRestore = null;
                pdfPane.unload();
                sidebar.liveText = "Live · watching for changes";
            }
            if (fragment) {
                scrollTimer.fragment = fragment;
                scrollTimer.restart();
            }
        }

        function onPdfLoaded(keep) {
            pdfPane.load(doc.fileUrl, keep, keep ? null : win.pendingRestore);
            if (!keep)
                win.pendingRestore = null;
            if (!keep)
                sidebar.liveText = "Live · watching for changes";
        }

        function onReloaded() {
            sidebar.liveText = "Live · reloaded just now";
            liveTimer.restart();
        }

        function onError(message) {
            win.toast(message);
        }

        function onClosed() {
            pdfPane.unload();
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
        title: "Open"
        nameFilters: ["Documents (*.md *.markdown *.mdown *.mkd *.mkdn *.mdx *.txt *.pdf)", "Markdown (*.md *.markdown *.mdown *.mkd *.mkdn *.mdx)", "PDF (*.pdf)", "All files (*)"]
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
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: openDialog.open()
    }
    Shortcut {
        sequences: win.menuKeys ? ["F5"] : ["Ctrl+R", "F5"]
        context: Qt.WindowShortcut
        onActivated: doc.reload(true)
    }
    Shortcut {
        sequences: win.menuKeys ? ["/"] : ["Ctrl+F", "/"]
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
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: win.toggleTheme()
    }
    Shortcut {
        sequence: "Ctrl+B"
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: win.toggleSidebar()
    }
    Shortcut {
        sequences: win.menuKeys ? ["Ctrl+="] : ["Ctrl++", "Ctrl+="]
        context: Qt.WindowShortcut
        onActivated: win.zoom(1)
    }
    Shortcut {
        sequence: "Ctrl+-"
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: win.zoom(-1)
    }
    Shortcut {
        sequence: "Ctrl+0"
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: win.zoom(0)
    }
    Shortcut {
        sequence: "Ctrl+P"
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: win.exportPdf()
    }
    Shortcut {
        sequence: "Ctrl+W"
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: win.goHome()
    }
    Shortcut {
        // Explicit keys only: StandardKey.Back/Forward overlap these on some platforms, and a repeated
        // sequence makes Qt treat the shortcut as ambiguous and ignore it.
        sequences: ["Alt+Left"]   // macOS: ⌘[ is in the Go menu
        context: Qt.WindowShortcut
        onActivated: win.goBack()
    }
    Shortcut {
        sequences: ["Alt+Right"]  // macOS: ⌘] is in the Go menu
        context: Qt.WindowShortcut
        onActivated: win.goForward()
    }
    Shortcut {
        sequences: [StandardKey.Copy]
        context: Qt.WindowShortcut
        enabled: win.pdfMode
        onActivated: pdfPane.copySelection()
    }
    Shortcut {
        sequence: "Ctrl+Q"
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: Qt.quit()
    }
    Shortcut {
        sequence: "Ctrl+Home"   // macOS: ⌘↑ is in the Go menu
        enabled: !win.menuKeys
        context: Qt.WindowShortcut
        onActivated: win.scrollToTop()
    }
    Shortcut {
        sequence: "F11"
        context: Qt.WindowShortcut
        onActivated: win.toggleFullScreen()
    }
}
