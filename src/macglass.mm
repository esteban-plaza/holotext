#include "macglass.h"

#import <AppKit/AppKit.h>

#include <QGuiApplication>
#include <QQuickWindow>

namespace holotext {

void prepareMacGlass()
{
    QQuickWindow::setDefaultAlphaBuffer(true);
}

void applyMacGlass(QQuickWindow* window)
{
    if (!window || QGuiApplication::platformName() == QLatin1String("offscreen"))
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
    // Offscreen has no NSWindow behind winId(); touching it crashes.
    if (!window || QGuiApplication::platformName() == QLatin1String("offscreen"))
        return;
    NSWindow* nsWindow = reinterpret_cast<NSView*>(window->winId()).window;
    nsWindow.appearance = [NSAppearance appearanceNamed:dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
}

bool macReduceMotion()
{
    return NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
}

bool macReduceTransparency()
{
    return NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency;
}

bool macIncreaseContrast()
{
    return NSWorkspace.sharedWorkspace.accessibilityDisplayShouldIncreaseContrast;
}

void observeMacAccessibility(std::function<void()> onChange)
{
    // The observer token is not kept: the app never stops listening.
    [NSWorkspace.sharedWorkspace.notificationCenter
        addObserverForName:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification
                    object:nil
                     queue:nil
                usingBlock:^(NSNotification*) {
                    onChange();
                }];
}

} // namespace holotext
