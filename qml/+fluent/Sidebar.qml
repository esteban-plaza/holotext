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
                        text: "holotext"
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
                        focusPolicy: Qt.NoFocus
                        background: Rectangle {
                            radius: 4
                            color: tabBtn.down ? Theme.fSubtlePressed : tabBtn.hovered ? Theme.fSubtle : "transparent"
                            Behavior on color {
                                ColorAnimation {
                                    duration: 83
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
                        onClicked: root.tab = index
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

                            background: Rectangle {
                                radius: 4
                                color: ob.active ? Theme.fSubtle : ob.down ? Theme.fSubtlePressed : ob.hovered ? Theme.fSubtle : "transparent"
                                Behavior on color {
                                    ColorAnimation {
                                        duration: 83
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
                        text: "Headings of the open document will appear here."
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
                    }

                    ListView {
                        id: fileList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.files
                        spacing: 2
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

                            background: Rectangle {
                                radius: 4
                                color: fb.active ? Theme.fSubtle : fb.down ? Theme.fSubtlePressed : fb.hovered ? Theme.fSubtle : "transparent"
                                Behavior on color {
                                    ColorAnimation {
                                        duration: 83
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

            // Stats card
            Rectangle {
                Layout.fillWidth: true
                Layout.margins: 4
                implicitHeight: statsCol.implicitHeight + 24
                radius: 8
                color: Theme.fCard
                border.width: 1
                border.color: Theme.fCardStroke

                ColumnLayout {
                    id: statsCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Column {
                            Layout.fillWidth: true
                            Label {
                                width: parent.width
                                text: root.fmt(root.stats.words)
                                color: Theme.fText
                                font.family: Theme.fFont
                                font.pixelSize: 20
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Label {
                                text: "Words"
                                color: Theme.fTextSecondary
                                font.family: Theme.fFont
                                font.pixelSize: 12
                            }
                        }
                        Column {
                            Layout.fillWidth: true
                            Label {
                                width: parent.width
                                text: root.fmt(root.stats.minutes)
                                color: Theme.fText
                                font.family: Theme.fFont
                                font.pixelSize: 20
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Label {
                                text: "Min read"
                                color: Theme.fTextSecondary
                                font.family: Theme.fFont
                                font.pixelSize: 12
                            }
                        }
                        Column {
                            Layout.fillWidth: true
                            Label {
                                width: parent.width
                                text: root.fmt(root.stats.diagrams)
                                color: Theme.fText
                                font.family: Theme.fFont
                                font.pixelSize: 20
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Label {
                                text: "Diagrams"
                                color: Theme.fTextSecondary
                                font.family: Theme.fFont
                                font.pixelSize: 12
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
                        }
                        Label {
                            Layout.fillWidth: true
                            text: root.liveText
                            color: Theme.fTextSecondary
                            font.family: Theme.fFont
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
