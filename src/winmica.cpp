#include "winmica.h"

#include <QOperatingSystemVersion>
#include <QQuickWindow>
#include <QSettings>

#include <dwmapi.h>
#include <windows.h>

namespace holotext {

namespace {

// Values from the Windows 11 SDK, spelled out so older SDK headers still build.
constexpr DWORD kUseImmersiveDarkMode = 20;  // DWMWA_USE_IMMERSIVE_DARK_MODE
constexpr DWORD kSystemBackdropType = 38;    // DWMWA_SYSTEMBACKDROP_TYPE
constexpr int kBackdropMainWindow = 2;       // DWMSBT_MAINWINDOW (Mica)

HWND hwndOf(QQuickWindow* window)
{
    return window ? reinterpret_cast<HWND>(window->winId()) : nullptr;
}

// Settings > Personalization > Colors > Transparency effects (1 = on).
int transparencyEffects()
{
    const QSettings personalize(
        QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize"),
        QSettings::NativeFormat);
    return personalize.value(QStringLiteral("EnableTransparency"), 1).toInt();
}

} // namespace

bool micaAvailable()
{
    static const bool available = [] {
        // HOLOTEXT_MICA=0 forces the solid chrome (e.g. on GPU-less VMs, where DWM can't draw Mica).
        if (qEnvironmentVariableIsSet("HOLOTEXT_MICA") && qEnvironmentVariableIntValue("HOLOTEXT_MICA") == 0)
            return false;
        const auto v = QOperatingSystemVersion::current();
        if (v.type() != QOperatingSystemVersion::Windows || v.majorVersion() < 10 || v.microVersion() < 22621)
            return false;
        // Remote sessions don't get the backdrop; DWM paints the area white instead.
        if (GetSystemMetrics(SM_REMOTESESSION))
            return false;
        return transparencyEffects() != 0;
    }();
    return available;
}

void prepareWinMica()
{
    if (micaAvailable()) {
        QQuickWindow::setDefaultAlphaBuffer(true);
        // Text over a see-through surface: grayscale antialiasing (ClearType fringes otherwise).
        QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering);
    }
}

void applyWinMica(QQuickWindow* window)
{
    HWND hwnd = hwndOf(window);
    if (!hwnd || !micaAvailable())
        return;
    window->setColor(Qt::transparent);
    // Let the backdrop extend under the whole client area.
    const MARGINS margins{-1, -1, -1, -1};
    DwmExtendFrameIntoClientArea(hwnd, &margins);
    const int backdrop = kBackdropMainWindow;
    DwmSetWindowAttribute(hwnd, kSystemBackdropType, &backdrop, sizeof(backdrop));
}

void setWinDarkMode(QQuickWindow* window, bool dark)
{
    HWND hwnd = hwndOf(window);
    if (!hwnd)
        return;
    const BOOL value = dark ? TRUE : FALSE;
    DwmSetWindowAttribute(hwnd, kUseImmersiveDarkMode, &value, sizeof(value));
}

bool winReduceMotion()
{
    BOOL animations = TRUE;
    if (!SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &animations, 0))
        return false;
    return animations == FALSE;
}

bool winReduceTransparency()
{
    return transparencyEffects() == 0;
}

} // namespace holotext
