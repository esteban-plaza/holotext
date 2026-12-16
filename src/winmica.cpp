#include "winmica.h"

#include <QOperatingSystemVersion>
#include <QQuickWindow>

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

} // namespace

bool micaAvailable()
{
    const auto v = QOperatingSystemVersion::current();
    return v.type() == QOperatingSystemVersion::Windows && v.majorVersion() >= 10 && v.microVersion() >= 22621;
}

void prepareWinMica()
{
    if (micaAvailable())
        QQuickWindow::setDefaultAlphaBuffer(true);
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

} // namespace holotext
