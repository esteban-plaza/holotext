#pragma once

class QQuickWindow;

namespace holotext {

// Windows 11 22H2+ (build 22621) can draw the Mica system backdrop.
bool micaAvailable();

// Call before the first window is created: windows get an alpha channel when Mica is available.
void prepareWinMica();

// Puts the Mica backdrop behind the whole window (title bar included); the QML scene must be
// transparent where Mica should show. No-op without Mica.
void applyWinMica(QQuickWindow* window);

// Dark or light title bar and Mica tint, following the app theme.
void setWinDarkMode(QQuickWindow* window, bool dark);

// System accessibility settings, read on each call.
// Animation effects off in Settings > Accessibility > Visual effects.
bool winReduceMotion();
// Transparency effects off in Settings > Personalization > Colors.
bool winReduceTransparency();

} // namespace holotext
