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
                        text: "holotext"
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
                        focusPolicy: Qt.NoFocus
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
                        onClicked: root.tab = 0
                    }
                    AbstractButton {
                        id: tabFiles
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        hoverEnabled: true
                        focusPolicy: Qt.NoFocus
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
                        onClicked: root.tab = 1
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
                        text: "Headings of the open document\nwill appear here."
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
                    }

                    ListView {
                        id: fileList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.files
                        spacing: 2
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

            // Stats card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: statsCol.implicitHeight + 24
                color: Theme.surface
                border.width: 1
                border.color: Theme.border
                radius: 10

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

                        Column {
                            Layout.fillWidth: true
                            Label {
                                width: parent.width
                                text: root.fmt(root.stats.words)
                                color: Theme.textStrong
                                font.pixelSize: 15
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Label {
                                text: "WORDS"
                                color: Theme.muted
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.8
                            }
                        }
                        Column {
                            Layout.fillWidth: true
                            Label {
                                width: parent.width
                                text: root.fmt(root.stats.minutes)
                                color: Theme.textStrong
                                font.pixelSize: 15
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Label {
                                text: "MIN READ"
                                color: Theme.muted
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.8
                            }
                        }
                        Column {
                            Layout.fillWidth: true
                            Label {
                                width: parent.width
                                text: root.fmt(root.stats.diagrams)
                                color: Theme.textStrong
                                font.pixelSize: 15
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Label {
                                text: "DIAGRAMS"
                                color: Theme.muted
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.8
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
                        }
                        Label {
                            Layout.fillWidth: true
                            text: root.liveText
                            color: Theme.muted
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
