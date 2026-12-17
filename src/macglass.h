#pragma once

#include <functional>

class QQuickWindow;

namespace holotext {

// Call before the first window is created: windows get an alpha channel.
void prepareMacGlass();

// Turns the window into a translucent, full-size-content macOS window with native
// vibrancy behind the QML scene. The QML chrome uses translucent colors on top of it.
void applyMacGlass(QQuickWindow* window);

// Makes the window material follow the app theme instead of the system appearance.
void setMacDarkAppearance(QQuickWindow* window, bool dark);

// System accessibility display options (System Settings > Accessibility > Display), read now.
bool macReduceMotion();
bool macReduceTransparency();
bool macIncreaseContrast();
// Calls onChange whenever those options change. The observer lives as long as the app.
void observeMacAccessibility(std::function<void()> onChange);

} // namespace holotext
