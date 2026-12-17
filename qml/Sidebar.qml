pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Holotext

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
    property string emptyOutlineText: "Headings of the open document\nwill appear here."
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
        root.tab = i;
        (i === 0 ? tabOutline : tabFiles).forceActiveFocus();
    }

    clip: true
    // With glass the window background paints the tint (it also covers the title bar strip).
    color: Theme.glass ? "transparent" : Theme.sidebar

    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: Theme.border
        visible: !Theme.glass
    }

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
            anchors.margins: 14
            anchors.topMargin: 16 + root.topInset
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Image {
                    source: Core.appIconUrl
                    sourceSize: Qt.size(60, 60)
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    fillMode: Image.PreserveAspectFit
                }
                ColumnLayout {
                    spacing: 0

                    Label {
                        text: "Holotext"
                        color: Theme.textStrong
                        font.pixelSize: 15
                        font.bold: true
                        font.letterSpacing: 0.3
                    }
                    Label {
                        text: "Markdown from the archives"
                        color: Theme.muted
                        font.pixelSize: 11
                    }
                }
            }

            // Segmented Outline / Files switch
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                color: Theme.surface
                border.width: 1
                border.color: Theme.border
                radius: 9

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 3
                    spacing: 2

                    AbstractButton {
                        id: tabOutline
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        hoverEnabled: true
                        focusPolicy: Qt.TabFocus
                        background: Rectangle {
                            radius: 7
                            color: root.tab === 0 ? Theme.accentSoft : "transparent"
                        }
                        contentItem: Label {
                            text: "Outline"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: (root.tab === 0 || tabOutline.hovered) ? Theme.textStrong : Theme.muted
                        }
                        Accessible.role: Accessible.PageTab
                        Accessible.name: "Outline"
                        Accessible.checkable: true
                        Accessible.checked: root.tab === 0
                        Keys.onReturnPressed: tabOutline.click()
                        Keys.onEnterPressed: tabOutline.click()
                        Keys.onRightPressed: root.selectTab(1)
                        onClicked: root.tab = 0

                        // Keyboard focus ring
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -3
                            visible: tabOutline.visualFocus
                            radius: 9
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.focusRing
                        }
                    }
                    AbstractButton {
                        id: tabFiles
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        hoverEnabled: true
                        focusPolicy: Qt.TabFocus
                        background: Rectangle {
                            radius: 7
                            color: root.tab === 1 ? Theme.accentSoft : "transparent"
                        }
                        contentItem: Label {
                            text: "Files"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: (root.tab === 1 || tabFiles.hovered) ? Theme.textStrong : Theme.muted
                        }
                        Accessible.role: Accessible.PageTab
                        Accessible.name: "Files"
                        Accessible.checkable: true
                        Accessible.checked: root.tab === 1
                        Keys.onReturnPressed: tabFiles.click()
                        Keys.onEnterPressed: tabFiles.click()
                        Keys.onLeftPressed: root.selectTab(0)
                        onClicked: root.tab = 1

                        // Keyboard focus ring
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -3
                            visible: tabFiles.visualFocus
                            radius: 9
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.focusRing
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
                        text: "ON THIS PAGE"
                        color: Theme.muted
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.2
                        leftPadding: 4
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
                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        delegate: AbstractButton {
                            id: ob
                            required property var modelData
                            readonly property bool active: modelData.id === root.activeId

                            width: outlineList.width
                            height: 28
                            hoverEnabled: true
                            focusPolicy: Qt.NoFocus
                            ToolTip.text: ob.modelData.text
                            ToolTip.delay: 800
                            ToolTip.visible: ob.hovered
                            Accessible.role: Accessible.ListItem
                            Accessible.name: ob.modelData.text
                            Accessible.description: "Level " + ob.modelData.depth

                            background: Rectangle {
                                radius: 7
                                color: ob.active ? Theme.accentSoft : ob.hovered ? Theme.hover : "transparent"
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2
                                    height: parent.height - 8
                                    color: Theme.accent
                                    visible: ob.active
                                }
                                // Current row of a focused list
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 7
                                    color: "transparent"
                                    border.width: 2
                                    border.color: Theme.focusRing
                                    visible: outlineList.activeFocus && ob.ListView.isCurrentItem
                                }
                            }

                            contentItem: Label {
                                text: ob.modelData.text
                                leftPadding: 6 + ob.modelData.depth * 14
                                rightPadding: 6
                                font.pixelSize: 13
                                font.weight: ob.modelData.depth === 0 ? Font.DemiBold : Font.Normal
                                color: (ob.active || ob.hovered) ? Theme.textStrong : Theme.text
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                            }

                            onClicked: root.headingClicked(ob.modelData.id)
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        visible: root.outline.length === 0
                        topPadding: 18
                        text: root.emptyOutlineText
                        color: Theme.muted
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                // Files page
                ColumnLayout {
                    spacing: 4

                    Label {
                        Layout.fillWidth: true
                        text: "IN " + (root.folderName || "").toUpperCase()
                        color: Theme.muted
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.2
                        leftPadding: 4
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
                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        delegate: AbstractButton {
                            id: fb
                            required property var modelData

                            width: fileList.width
                            height: 30
                            leftPadding: 6
                            rightPadding: 6
                            hoverEnabled: true
                            focusPolicy: Qt.NoFocus
                            ToolTip.text: fb.modelData.path
                            ToolTip.delay: 800
                            ToolTip.visible: fb.hovered
                            Accessible.role: Accessible.ListItem
                            Accessible.name: fb.modelData.name

                            background: Rectangle {
                                radius: 7
                                color: fb.modelData.current ? Theme.accentSoft : fb.hovered ? Theme.hover : "transparent"
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2
                                    height: parent.height - 8
                                    color: Theme.accent
                                    visible: !!fb.modelData.current
                                }
                                // Current row of a focused list
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 7
                                    color: "transparent"
                                    border.width: 2
                                    border.color: Theme.focusRing
                                    visible: fileList.activeFocus && fb.ListView.isCurrentItem
                                }
                            }

                            contentItem: RowLayout {
                                spacing: 8

                                Icon {
                                    name: "file"
                                    size: 16
                                    color: fb.modelData.current ? Theme.accent : Theme.muted
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: fb.modelData.name
                                    font.pixelSize: 13
                                    color: (fb.modelData.current || fb.hovered) ? Theme.textStrong : Theme.text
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
                implicitHeight: statsCol.implicitHeight + 24
                color: Theme.surface
                border.width: 1
                border.color: Theme.border
                radius: 10
                Accessible.role: Accessible.StaticText
                Accessible.name: root.statsSpeech

                ColumnLayout {
                    id: statsCol
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    anchors.topMargin: 12
                    anchors.bottomMargin: 12
                    spacing: 10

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
                                    color: Theme.textStrong
                                    font.pixelSize: 15
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Accessible.ignored: true
                                }
                                Label {
                                    text: tile.modelData.label
                                    color: Theme.muted
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 0.8
                                    font.capitalization: Font.AllUppercase
                                    Accessible.ignored: true
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        Rectangle {
                            Layout.preferredWidth: 8
                            Layout.preferredHeight: 8
                            radius: 4
                            color: root.live ? Theme.live : Theme.muted
                            Accessible.ignored: true
                        }
                        Label {
                            Layout.fillWidth: true
                            text: root.liveText
                            color: Theme.muted
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            Accessible.ignored: true
                        }
                    }
                }
            }
        }
    }
}
