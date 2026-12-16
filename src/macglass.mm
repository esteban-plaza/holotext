#include "macglass.h"

#import <AppKit/AppKit.h>

#include <QQuickWindow>

namespace holotext {

void prepareMacGlass()
{
    QQuickWindow::setDefaultAlphaBuffer(true);
}

void applyMacGlass(QQuickWindow* window)
{
    if (!window)
        return;
    window->setColor(Qt::transparent);

    NSView* qtView = reinterpret_cast<NSView*>(window->winId());
    NSWindow* nsWindow = qtView.window;
    if (!nsWindow)
        return;

    // Content runs under the title bar; the traffic lights float over the sidebar.
    nsWindow.styleMask |= NSWindowStyleMaskFullSizeContentView;
    nsWindow.titlebarAppearsTransparent = YES;
    nsWindow.titleVisibility = NSWindowTitleHidden;
    nsWindow.opaque = NO;
    nsWindow.backgroundColor = NSColor.clearColor;

    // Qt's view is the window's content view, so the material goes below it in the frame view.
    NSView* frameView = nsWindow.contentView.superview;
    if (!frameView)
        return;

    // The window-wide material. (NSGlassEffectView is meant for individual controls: as a
    // full-window backdrop it draws a rim along the window edges.)
    NSVisualEffectView* material = [[NSVisualEffectView alloc] initWithFrame:frameView.bounds];
    material.material = NSVisualEffectMaterialSidebar;
    material.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    material.state = NSVisualEffectStateFollowsWindowActiveState;
    material.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [frameView addSubview:material positioned:NSWindowBelow relativeTo:nsWindow.contentView];
}

void setMacDarkAppearance(QQuickWindow* window, bool dark)
{
    if (!window)
        return;
    NSWindow* nsWindow = reinterpret_cast<NSView*>(window->winId()).window;
    nsWindow.appearance = [NSAppearance appearanceNamed:dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
}

} // namespace holotext
