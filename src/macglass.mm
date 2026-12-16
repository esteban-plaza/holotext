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

    NSView* material = nil;
    if (Class glassClass = NSClassFromString(@"NSGlassEffectView")) {
        // macOS 26 Liquid Glass. The view draws a bright rim along its own edges, which is meant
        // for floating controls: make it larger than the window so the rim is clipped away and
        // only the glass itself shows behind the window.
        const CGFloat outset = 48;
        material = [[glassClass alloc] initWithFrame:NSInsetRect(frameView.bounds, -outset, -outset)];
    } else {
        NSVisualEffectView* effect = [[NSVisualEffectView alloc] initWithFrame:frameView.bounds];
        effect.material = NSVisualEffectMaterialSidebar;
        effect.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        effect.state = NSVisualEffectStateFollowsWindowActiveState;
        material = effect;
    }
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
