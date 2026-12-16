import QtQuick
import QtQuick.Shapes
import Holotext

// Fluent icon: Segoe Fluent Icons glyphs when the font exists, otherwise the Lucide line
// icons from the base component (the fallback for previews on other platforms).
Item {
    id: root

    property string name
    property color color: Theme.fText
    property real size: 18
    property real stroke: 1.9

    implicitWidth: size
    implicitHeight: size

    readonly property bool hasFluentFont: Qt.fontFamilies().indexOf(Theme.fIconFont) !== -1

    readonly property var glyphs: ({
            open: "",
            reload: "",
            sun: "",
            moon: "",
            search: "",
            sidebar: "",
            pdf: "",
            zoom_in: "",
            zoom_out: "",
            up: "",
            down: "",
            close: "",
            file: "",
            home: "",
            back: "\uE72B",
            forward: "\uE72A",
            top: "\uE74A"
        })

    readonly property var paths: ({
            open: "M6 14l1.5-2.9A2 2 0 0 1 9.2 10H20a2 2 0 0 1 1.9 2.5l-1.5 6A2 2 0 0 1 18.4 20H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3.9a2 2 0 0 1 1.7.9l.8 1.2a2 2 0 0 0 1.7.9H18a2 2 0 0 1 2 2v2",
            reload: "M21 12a9 9 0 1 1-2.6-6.4L21 8M21 3v5h-5",
            sun: "M8 12a4 4 0 1 0 8 0a4 4 0 1 0-8 0M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M6.3 17.7l-1.4 1.4M19.1 4.9l-1.4 1.4",
            moon: "M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9z",
            search: "M4 11a7 7 0 1 0 14 0a7 7 0 1 0-14 0M21 21l-4.3-4.3",
            sidebar: "M5 3h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM9 3v18",
            pdf: "M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8zM14 3v5h5M12 11v6M9 14l3 3 3-3",
            zoom_in: "M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M12 8v8M8 12h8",
            zoom_out: "M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M8 12h8",
            up: "M18 15l-6-6-6 6",
            down: "M6 9l6 6 6-6",
            close: "M18 6L6 18M6 6l12 12",
            file: "M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8zM14 3v5h5M9 13h6M9 17h4",
            home: "M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z",
            back: "M19 12H5M12 19l-7-7 7-7",
            forward: "M5 12h14M12 5l7 7-7 7",
            top: "M12 19V5M5 12l7-7 7 7"
        })

    Text {
        anchors.centerIn: parent
        visible: root.hasFluentFont
        font.family: Theme.fIconFont
        font.pixelSize: root.size * 0.89
        color: root.color
        text: root.glyphs[root.name] || ""
    }

    Shape {
        visible: !root.hasFluentFont
        width: 24
        height: 24
        transformOrigin: Item.TopLeft
        scale: root.size / 24
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: root.paths[root.name] || ""
            }
        }
    }
}
