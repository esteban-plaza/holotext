pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.FluentWinUI3
import Holotext

// WinUI NavigationView pane: SelectorBar tabs, accent pill on the active item.
Rectangle {
    id: root

    property var outline: []
    property string activeId: ""
    property var files: []
    property string folderName: ""
    property var stats: ({})
    property string liveText: "No document"
    property bool live: false
    property int tab: 0
    // macOS traffic lights
    property real topInset: 0
    property var tiles: null   // optional [{value, label}] replacing the default stats tiles (used for PDFs)
    property string emptyOutlineText: "Headings of the open document will appear here."
    readonly property var statTiles: tiles ? tiles : [
        { value: stats.words, label: "Words" },
        { value: stats.minutes, label: "Min read" },
        { value: stats.diagrams, label: "Diagrams" }
    ]
    // Spoken summary of the stats card: "243 words, 1 minute read, 7 diagrams. Live · watching…"
    readonly property string statsSpeech: root.statTiles.map(t => root.tileSpeech(t)).join(", ") + ". " + root.liveText

    signal headingClicked(string id)
    signal fileClicked(string path)

    function outlineIndex(id) {
        for (let i = 0; i < root.outline.length; i++) {
            if (root.outline[i].id === id)
                return i;
        }
        return -1;
    }

    function fmt(v) {
        return v !== undefined ? Number(v).toLocaleString(Qt.locale(), "f", 0) : "–";
    }

    function tileSpeech(t) {
        const v = root.fmt(t.value);
        switch (t.label) {
        case "Words": return v + " words";
        case "Min read": return v + (t.value === 1 ? " minute read" : " minutes read");
        case "Diagrams": return v + " diagrams";
        case "Pages": return v + " pages";
        case "Page": return "page " + v;
        default: return v + " " + t.label.toLowerCase();
        }
    }

    function selectTab(i) {
        if (i < 0 || i > 1)
            return;
        root.tab = i;
        tabRepeater.itemAt(i).forceActiveFocus();
    }

    clip: true
    // Fluent draws straight on Mica when glass is on; otherwise the solid pane base.
    color: Theme.glass ? "transparent" : Theme.fSolidBase

    Connections {
        target: root
        function onActiveIdChanged() {
            const i = root.outlineIndex(root.activeId);
            if (i >= 0)
                outlineList.positionViewAtIndex(i, ListView.Contain);
        }
    }

    // Fixed width so animating the root width clips instead of reflowing.
    Item {
        id: content
        width: 280
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            anchors.topMargin: 12 + root.topInset
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                spacing: 10

                Image {
                    source: Core.appIconUrl
                    sourceSize: Qt.size(48, 48)
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    fillMode: Image.PreserveAspectFit
                }
                ColumnLayout {
                    spacing: 0

                    Text {
                        text: "Holotext"
                        color: Theme.fText
                        font.family: Theme.fFont
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Markdown from the archives"
                        color: Theme.fTextSecondary
                        font.family: Theme.fFont
                        font.pixelSize: 12
                    }
                }
            }

            // SelectorBar: Outline / Files
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                spacing: 0

                Repeater {
                    id: tabRepeater
                    model: ["Outline", "Files"]

                    AbstractButton {
                        id: tabBtn
                        required property string modelData
                        required property int index
                        readonly property bool selected: root.tab === index

                        Layout.fillWidth: true
                        implicitHeight: 36
                        leftPadding: 12
                        rightPadding: 12
                        hoverEnabled: true
                        focusPolicy: Qt.TabFocus
                        background: Rectangle {
                            radius: 4
                            color: tabBtn.down ? Theme.fSubtlePressed : tabBtn.hovered ? Theme.fSubtle : "transparent"
                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.reduceMotion ? 0 : 83
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 2
                                width: 16
                                height: 3
                                radius: 1.5
                                color: Theme.fAccent
                                visible: tabBtn.selected
                            }
                        }
                        contentItem: Text {
                            text: tabBtn.modelData
                            font.family: Theme.fFont
                            font.pixelSize: 14
                            font.weight: tabBtn.selected ? Font.DemiBold : Font.Normal
                            color: (tabBtn.selected || tabBtn.hovered) ? Theme.fText : Theme.fTextSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        Accessible.role: Accessible.PageTab
                        Accessible.name: tabBtn.modelData
                        Accessible.checkable: true
                        Accessible.checked: tabBtn.selected
                        Keys.onReturnPressed: tabBtn.click()
                        Keys.onEnterPressed: tabBtn.click()
                        Keys.onLeftPressed: root.selectTab(tabBtn.index - 1)
                        Keys.onRightPressed: root.selectTab(tabBtn.index + 1)
                        onClicked: root.tab = index

                        // WinUI focus visual: 2px outer stroke plus 1px inner stroke.
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -2
                            visible: tabBtn.visualFocus
                            radius: 6
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.fText
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            visible: tabBtn.visualFocus
                            radius: 3
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.fSolidBase
                        }
                    }
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.tab

                // Outline page
                ColumnLayout {
                    spacing: 4

                    Label {
                        Layout.fillWidth: true
                        text: "On this page"
                        color: Theme.fTextSecondary
                        font.family: Theme.fFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        leftPadding: 12
                        bottomPadding: 4
                        Accessible.role: Accessible.Heading
                    }

                    ListView {
                        id: outlineList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: root.outline.length > 0
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.outline
                        spacing: 2
                        activeFocusOnTab: true
                        keyNavigationEnabled: true
                        Accessible.role: Accessible.List
                        Accessible.name: "Outline"
                        Keys.onReturnPressed: {
                            if (currentIndex >= 0)
                                root.headingClicked(root.outline[currentIndex].id);
                        }
                        Keys.onEnterPressed: {
                            if (currentIndex >= 0)
                                root.headingClicked(root.outline[currentIndex].id);
                        }
                        Keys.onSpacePressed: {
                            if (currentIndex >= 0)
                                root.headingClicked(root.outline[currentIndex].id);
                        }
                        Keys.onPressed: function (event) {
                            if (event.key === Qt.Key_Home)
                                currentIndex = 0;
                            else if (event.key === Qt.Key_End)
                                currentIndex = count - 1;
                            else
                                return;
                            event.accepted = true;
                        }
                        ScrollBar.vertical: ScrollBar {}

                        delegate: AbstractButton {
                            id: ob
                            required property var modelData
                            readonly property bool active: modelData.id === root.activeId

                            width: outlineList.width
                            height: 36
                            hoverEnabled: true
                            focusPolicy: Qt.NoFocus
                            ToolTip.text: ob.modelData.text
                            ToolTip.delay: 800
                            ToolTip.visible: ob.hovered
                            Accessible.role: Accessible.ListItem
                            Accessible.name: ob.modelData.text
                            Accessible.description: "Level " + ob.modelData.depth

                            background: Rectangle {
                                radius: 4
                                color: ob.active ? Theme.fSubtle : ob.down ? Theme.fSubtlePressed : ob.hovered ? Theme.fSubtle : "transparent"
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.reduceMotion ? 0 : 83
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                // NavigationView indicator
                                Rectangle {
                                    x: 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 3
                                    height: 16
                                    radius: 1.5
                                    color: Theme.fAccent
                                    visible: ob.active
                                }
                                // Current row of a focused list: WinUI focus visual
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 4
                                    color: "transparent"
                                    border.width: 2
                                    border.color: Theme.fText
                                    visible: outlineList.activeFocus && ob.ListView.isCurrentItem
                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        radius: 2
                                        color: "transparent"
                                        border.width: 1
                                        border.color: Theme.fSolidBase
                                    }
                                }
                            }

                            contentItem: Label {
                                text: ob.modelData.text
                                leftPadding: 12 + ob.modelData.depth * 16
                                rightPadding: 8
                                font.family: Theme.fFont
                                font.pixelSize: 14
                                font.weight: ob.modelData.depth === 0 ? Font.DemiBold : Font.Normal
                                color: Theme.fText
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                            }

                            onClicked: root.headingClicked(ob.modelData.id)
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        visible: root.outline.length === 0
                        topPadding: 8
                        leftPadding: 12
                        text: root.emptyOutlineText
                        color: Theme.fTextSecondary
                        font.family: Theme.fFont
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }

                // Files page
                ColumnLayout {
                    spacing: 4

                    Label {
                        Layout.fillWidth: true
                        text: "In " + (root.folderName || "this folder")
                        color: Theme.fTextSecondary
                        font.family: Theme.fFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        leftPadding: 12
                        bottomPadding: 4
                        Accessible.role: Accessible.Heading
                    }

                    ListView {
                        id: fileList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.files
                        spacing: 2
                        activeFocusOnTab: true
                        keyNavigationEnabled: true
                        Accessible.role: Accessible.List
                        Accessible.name: "Files"
                        Keys.onReturnPressed: {
                            if (currentIndex >= 0)
                                root.fileClicked(root.files[currentIndex].path);
                        }
                        Keys.onEnterPressed: {
                            if (currentIndex >= 0)
                                root.fileClicked(root.files[currentIndex].path);
                        }
                        Keys.onSpacePressed: {
                            if (currentIndex >= 0)
                                root.fileClicked(root.files[currentIndex].path);
                        }
                        Keys.onPressed: function (event) {
                            if (event.key === Qt.Key_Home)
                                currentIndex = 0;
                            else if (event.key === Qt.Key_End)
                                currentIndex = count - 1;
                            else
                                return;
                            event.accepted = true;
                        }
                        ScrollBar.vertical: ScrollBar {}

                        delegate: AbstractButton {
                            id: fb
                            required property var modelData
                            readonly property bool active: !!modelData.current

                            width: fileList.width
                            height: 36
                            hoverEnabled: true
                            focusPolicy: Qt.NoFocus
                            ToolTip.text: fb.modelData.path
                            ToolTip.delay: 800
                            ToolTip.visible: fb.hovered
                            Accessible.role: Accessible.ListItem
                            Accessible.name: fb.modelData.name

                            background: Rectangle {
                                radius: 4
                                color: fb.active ? Theme.fSubtle : fb.down ? Theme.fSubtlePressed : fb.hovered ? Theme.fSubtle : "transparent"
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.reduceMotion ? 0 : 83
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                Rectangle {
                                    x: 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 3
                                    height: 16
                                    radius: 1.5
                                    color: Theme.fAccent
                                    visible: fb.active
                                }
                                // Current row of a focused list: WinUI focus visual
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 4
                                    color: "transparent"
                                    border.width: 2
                                    border.color: Theme.fText
                                    visible: fileList.activeFocus && fb.ListView.isCurrentItem
                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        radius: 2
                                        color: "transparent"
                                        border.width: 1
                                        border.color: Theme.fSolidBase
                                    }
                                }
                            }

                            contentItem: RowLayout {
                                spacing: 12

                                Icon {
                                    Layout.leftMargin: 12
                                    name: "file"
                                    size: 16
                                    color: fb.active ? Theme.fAccent : Theme.fTextSecondary
                                }
                                Label {
                                    Layout.fillWidth: true
                                    Layout.rightMargin: 8
                                    text: fb.modelData.name
                                    font.family: Theme.fFont
                                    font.pixelSize: 14
                                    color: Theme.fText
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            onClicked: root.fileClicked(fb.modelData.path)
                        }
                    }
                }
            }

            // Stats card: one spoken summary instead of its separate labels.
            Rectangle {
                Layout.fillWidth: true
                Layout.margins: 4
                implicitHeight: statsCol.implicitHeight + 24
                radius: 8
                color: Theme.fCard
                border.width: 1
                border.color: Theme.fCardStroke
                Accessible.role: Accessible.StaticText
                Accessible.name: root.statsSpeech

                ColumnLayout {
                    id: statsCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: root.statTiles
                            delegate: Column {
                                id: tile
                                required property var modelData
                                Layout.fillWidth: true
                                Label {
                                    width: parent.width
                                    text: root.fmt(tile.modelData.value)
                                    color: Theme.fText
                                    font.family: Theme.fFont
                                    font.pixelSize: 20
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                    Accessible.ignored: true
                                }
                                Label {
                                    text: tile.modelData.label
                                    color: Theme.fTextSecondary
                                    font.family: Theme.fFont
                                    font.pixelSize: 12
                                    Accessible.ignored: true
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 8
                            Layout.preferredHeight: 8
                            radius: 4
                            color: root.live ? Theme.live : Theme.fTextTertiary
                            Accessible.ignored: true
                        }
                        Label {
                            Layout.fillWidth: true
                            text: root.liveText
                            color: Theme.fTextSecondary
                            font.family: Theme.fFont
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            Accessible.ignored: true
                        }
                    }
                }
            }
        }
    }
}
