pragma Singleton
import QtQuick
import Holotext

// Palette for the window chrome; keep it in sync with the tokens in data/web/style.css.
QtObject {
    property string name: "dark"
    readonly property bool dark: name !== "light"
    // macOS: translucent chrome over native vibrancy
    readonly property bool glass: Core.platformMac

    readonly property color bg: dark ? "#0e1118" : "#f7f7fa"
    readonly property color sidebar: dark ? "#0b0e14" : "#eff0f5"
    readonly property color surface: dark ? "#151a24" : "#ffffff"
    readonly property color surface2: dark ? "#1b2130" : "#e8e9f0"
    readonly property color border: dark ? "#1f2533" : "#e1e3ec"
    readonly property color text: dark ? "#c9cfdb" : "#3a4150"
    readonly property color textStrong: dark ? "#f4f6fb" : "#0f1420"
    readonly property color muted: dark ? "#7a8397" : "#6b7385"
    readonly property color accent: dark ? "#8b7bff" : "#6d5dfc"
    readonly property color accent2: dark ? "#22d3ee" : "#0891b2"
    readonly property color accentSoft: dark ? "#298b7bff" : "#1f6d5dfc"
    readonly property color hover: dark ? "#0dffffff" : "#0d0f172a"
    readonly property color live: dark ? "#34d399" : "#059669"

    // Glass chrome, used only when glass is true
    readonly property color chromeBg: dark ? "#990e1118" : "#b3f7f7fa"
    readonly property color sidebarBg: dark ? "#660b0e14" : "#80eff0f5"

    readonly property color windowBg: glass ? "transparent" : bg
}
