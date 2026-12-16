#pragma once

class QQuickWindow;

namespace holotext {

// Call before the first window is created: windows get an alpha channel.
void prepareMacGlass();

// Turns the window into a translucent, full-size-content macOS window with native
// vibrancy behind the QML scene. The QML chrome uses translucent colors on top of it.
void applyMacGlass(QQuickWindow* window);

} // namespace holotext
