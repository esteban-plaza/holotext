pragma Singleton
import QtQuick
import Holotext

// Palette for the window chrome; keep it in sync with the tokens in data/web/style.css.
QtObject {
    property string name: "dark"
    readonly property bool dark: name !== "light"
    // Translucent chrome over a native backdrop: macOS vibrancy / Liquid Glass, Windows 11 Mica.
    // With Reduce Transparency the chrome is solid.
    readonly property bool glass: Core.platformGlass && !Core.reduceTransparency
    // Windows: Fluent (WinUI 3) chrome, from the qml/+fluent/ components.
    readonly property bool fluent: Core.fluent
    // Accessibility: the chrome skips its animations under Reduce Motion, and strengthens
    // its borders and secondary text under Increase Contrast.
    readonly property bool reduceMotion: Core.reduceMotion
    readonly property bool increaseContrast: Core.increaseContrast

    readonly property color bg: dark ? "#0e1118" : "#f7f7fa"
    readonly property color sidebar: dark ? "#0b0e14" : "#eff0f5"
    readonly property color surface: dark ? "#151a24" : "#ffffff"
    readonly property color surface2: dark ? "#1b2130" : "#e8e9f0"
    readonly property color border: increaseContrast ? (dark ? "#646e88" : "#7c8396") : fluent ? fDivider : dark ? "#1f2533" : "#e1e3ec"
    readonly property color text: dark ? "#c9cfdb" : "#3a4150"
    readonly property color textStrong: dark ? "#f4f6fb" : "#0f1420"
    // WCAG AA (4.5:1) on bg, sidebar, surface and surface2 of each theme.
    readonly property color muted: increaseContrast ? text : dark ? "#7f889c" : "#5f6878"
    readonly property color accent: dark ? "#8b7bff" : "#6d5dfc"
    readonly property color accent2: dark ? "#22d3ee" : "#0891b2"
    readonly property color accentSoft: dark ? "#298b7bff" : "#1f6d5dfc"
    readonly property color hover: dark ? "#0dffffff" : "#0d0f172a"
    readonly property color live: dark ? "#34d399" : "#059669"
    // Keyboard focus ring (3:1 or better on every chrome background).
    readonly property color focusRing: dark ? "#a99dff" : "#5b4be8"

    // Glass chrome, used only when glass is true. Fluent draws straight on Mica.
    readonly property color chromeBg: fluent ? "transparent" : dark ? "#990e1118" : "#b3f7f7fa"
    readonly property color sidebarBg: fluent ? "transparent" : dark ? "#660b0e14" : "#80eff0f5"

    // ── Fluent (WinUI 3) tokens, used by qml/+fluent/ ──
    readonly property string fFont: "Segoe UI Variable Text"
    readonly property string fDisplayFont: "Segoe UI Variable Display"
    readonly property string fIconFont: "Segoe Fluent Icons"
    readonly property color fText: dark ? "#ffffff" : "#e4000000"
    readonly property color fTextSecondary: dark ? "#c5ffffff" : "#9e000000"
    readonly property color fTextTertiary: dark ? "#87ffffff" : "#72000000"
    readonly property color fSubtle: dark ? "#0fffffff" : "#09000000"          // hover
    readonly property color fSubtlePressed: dark ? "#0affffff" : "#06000000"
    readonly property color fCard: dark ? "#0dffffff" : "#b3ffffff"
    readonly property color fCardStroke: dark ? "#19000000" : "#0f000000"
    readonly property color fControlStroke: dark ? "#12ffffff" : "#0f000000"
    readonly property color fDivider: dark ? "#15ffffff" : "#0f000000"
    readonly property color fFlyout: dark ? "#2c2c2c" : "#f9f9f9"
    readonly property color fSolidBase: dark ? "#202020" : "#f3f3f3"   // window without Mica
    readonly property color fAccent: dark ? Qt.lighter(Core.systemAccent, 1.55) : Qt.darker(Core.systemAccent, 1.1)
    readonly property color fOnAccent: dark ? "#000000" : "#ffffff"
    readonly property color fAccentSoft: Qt.rgba(fAccent.r, fAccent.g, fAccent.b, dark ? 0.16 : 0.12)

    readonly property color windowBg: glass ? "transparent" : bg
}
