import QtQuick
import QtQuick.Controls
import QtQuick.Pdf
import Holotext

Item {
    id: root
    // A pinch zoom scales the page live before it re-renders: without clipping it spills over the
    // toolbar and the sidebar.
    clip: true
    // API
    readonly property int pageCount: pdfDoc.pageCount
    readonly property int currentPage: view.currentPage
    readonly property real zoom: view.renderScale
    property var outline: []           // [{text, id, depth, page, location, zoom}]
    readonly property string activeOutlineId: {
        let id = "";
        for (const e of root.outline)
            if (e.page <= root.currentPage)
                id = e.id;
        return id;
    }
    signal viewChanged()                // debounced 150 ms after currentPage / renderScale change
    signal searchResults(string text)  // "3/12", "No results" or "" (for FindBar.countText)
    signal failed(string message)

    property var pending: null

    function load(url, keepPosition, restore) {
        pending = keepPosition ? viewState() : (restore || null);
        // Force a reload even for the same URL.
        if (String(pdfDoc.source) === String(url))
            pdfDoc.source = "";
        pdfDoc.source = url;
    }

    function unload() {
        pending = null;
        if (String(pdfDoc.source) !== "")
            pdfDoc.source = "";
    }

    function viewState() {
        return { page: view.currentPage, zoom: view.renderScale };
    }

    function restoreView(state) {
        if (state.zoom !== undefined)
            view.renderScale = state.zoom;
        if (state.page !== undefined)
            view.goToPage(state.page);
    }

    function fitWidth() {
        view.scaleToWidth(root.width - 48, root.height);
        view.renderScale = Math.min(view.renderScale, 1.5);
    }

    function zoomStep(direction) {
        if (direction === 0)
            fitWidth();
        else
            view.renderScale = Core.nextZoom(view.renderScale, direction);
    }

    function rebuildOutline() {
        root.outline = Core.flattenTree(bookmarks).map((e, i) => ({
            text: e.title,
            id: "b" + i,
            depth: e.depth,
            page: e.page,
            location: e.location,
            zoom: e.zoom
        }));
    }

    function goToOutline(id) {
        for (const e of root.outline) {
            if (e.id === id) {
                view.goToLocation(e.page, e.location, e.zoom > 0 ? e.zoom : view.renderScale);
                return;
            }
        }
    }

    function emitSearchText() {
        if (view.searchString === "")
            return;
        const count = view.searchModel.count;
        root.searchResults(count ? (view.searchModel.currentResult + 1) + "/" + count : "No results");
    }

    function find(text, backward) {
        if (text === "") {
            view.searchString = "";
            root.searchResults("");
        } else if (view.searchString !== text) {
            view.searchString = text;   // first result is selected automatically
            root.emitSearchText();
        } else {
            if (backward)
                view.searchBack();
            else
                view.searchForward();
            root.emitSearchText();
        }
    }

    function copySelection() {
        view.copySelectionToClipboard();
    }

    PdfDocument {
        id: pdfDoc
    }

    Connections {
        target: pdfDoc
        function onStatusChanged() {
            if (pdfDoc.status === PdfDocument.Ready) {
                Qt.callLater(root.rebuildOutline);
                const p = root.pending;
                root.pending = null;
                if (p)
                    root.restoreView(p);
                else
                    root.fitWidth();
            } else if (pdfDoc.status === PdfDocument.Error) {
                root.failed("Cannot open this PDF");
            }
        }
    }

    PdfBookmarkModel {
        id: bookmarks
        document: pdfDoc
    }

    Connections {
        target: bookmarks
        function onModelReset() { root.rebuildOutline(); }
    }

    Connections {
        target: view.searchModel
        function onCountChanged() { root.emitSearchText(); }
        function onCurrentResultChanged() { root.emitSearchText(); }
    }

    Timer {
        id: viewTimer
        interval: 150
        onTriggered: root.viewChanged()
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.glass ? "transparent" : Theme.bg
    }

    PdfMultiPageView {
        id: view
        anchors.fill: parent
        clip: true
        document: pdfDoc
        Accessible.role: Accessible.Document
        Accessible.name: "PDF, page " + (root.currentPage + 1) + " of " + root.pageCount
        onCurrentPageChanged: viewTimer.restart()
        onRenderScaleChanged: viewTimer.restart()
    }

    // Back-to-top pill, shown from the third page on in a document of four or more pages.
    Rectangle {
        id: topPill
        readonly property bool showTop: root.pageCount >= 4 && root.currentPage >= 2

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 28
        anchors.bottomMargin: 28
        height: 36
        width: topRow.implicitWidth + 32
        radius: 18
        color: topHover.hovered ? Theme.surface2 : Theme.surface
        border.width: 1
        border.color: Theme.border
        opacity: showTop ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: Theme.reduceMotion ? 0 : 160 }
        }

        Accessible.role: Accessible.Button
        Accessible.name: "Back to top"
        Accessible.onPressAction: view.goToPage(0)
        activeFocusOnTab: true
        Keys.onReturnPressed: view.goToPage(0)
        Keys.onEnterPressed: view.goToPage(0)
        Keys.onSpacePressed: view.goToPage(0)

        // Keyboard focus ring
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            visible: topPill.activeFocus
            radius: 21
            color: "transparent"
            border.width: 2
            border.color: Theme.focusRing
        }

        Row {
            id: topRow
            anchors.centerIn: parent
            spacing: 6

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "top"
                size: 16
                color: Theme.textStrong
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Top"
                color: Theme.textStrong
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }

        HoverHandler {
            id: topHover
        }
        TapHandler {
            onTapped: view.goToPage(0)
        }
    }
}
