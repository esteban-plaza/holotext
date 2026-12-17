#include "a11ycheck.h"

#include <QAccessible>
#include <QAccessibleInterface>
#include <QQuickWindow>
#include <QRect>
#include <QSet>
#include <QString>

namespace holotext {

namespace {

constexpr int kMaxDepth = 64;

// Roles that must have a name for a screen reader to announce them.
bool needsName(QAccessible::Role role)
{
    switch (role) {
    case QAccessible::Button:
    case QAccessible::CheckBox:
    case QAccessible::RadioButton:
    case QAccessible::PageTab:
    case QAccessible::ComboBox:
    case QAccessible::EditableText:
    case QAccessible::SpinBox:
    case QAccessible::Slider:
    case QAccessible::Link:
    case QAccessible::MenuItem:
        return true;
    default:
        return false;
    }
}

// Controls the user must be able to reach with the keyboard.
bool needsFocus(QAccessible::Role role)
{
    switch (role) {
    case QAccessible::Button:
    case QAccessible::CheckBox:
    case QAccessible::RadioButton:
    case QAccessible::PageTab:
    case QAccessible::EditableText:
    case QAccessible::Slider:
    case QAccessible::ComboBox:
        return true;
    default:
        return false;
    }
}

QString roleName(QAccessible::Role role)
{
    switch (role) {
    case QAccessible::Button: return QStringLiteral("Button");
    case QAccessible::CheckBox: return QStringLiteral("CheckBox");
    case QAccessible::RadioButton: return QStringLiteral("RadioButton");
    case QAccessible::PageTab: return QStringLiteral("PageTab");
    case QAccessible::ComboBox: return QStringLiteral("ComboBox");
    case QAccessible::EditableText: return QStringLiteral("EditableText");
    case QAccessible::SpinBox: return QStringLiteral("SpinBox");
    case QAccessible::Slider: return QStringLiteral("Slider");
    case QAccessible::Link: return QStringLiteral("Link");
    case QAccessible::MenuItem: return QStringLiteral("MenuItem");
    case QAccessible::ListItem: return QStringLiteral("ListItem");
    default: return QStringLiteral("role 0x%1").arg(static_cast<int>(role), 0, 16);
    }
}

struct Walker {
    QTextStream& out;
    QSet<const void*> visited;
    int problems = 0;

    void report(const QString& message)
    {
        ++problems;
        out << "a11y: " << message << "\n";
    }

    void visit(QAccessibleInterface* iface, int depth)
    {
        if (!iface || depth > kMaxDepth)
            return;

        // Cycle guard: the QObject identifies a node; interfaces without one are identified by pointer.
        QObject* object = iface->object();
        const void* key = object ? static_cast<const void*>(object) : static_cast<const void*>(iface);
        if (visited.contains(key))
            return;
        visited.insert(key);

        // Chromium exposes its own accessibility tree for web content.
        if (object && object->inherits("QQuickWebEngineView"))
            return;

        const QAccessible::State state = iface->state();
        if (state.invisible)
            return;

        const QRect rect = iface->rect();
        const bool sized = rect.width() > 0 && rect.height() > 0;
        if (sized) {
            const QAccessible::Role role = iface->role();
            const QString name = iface->text(QAccessible::Name).trimmed();
            const QString where = [&] {
                const QString id = object && !object->objectName().isEmpty()
                                       ? object->objectName()
                                       : QString::fromLatin1(object ? object->metaObject()->className() : "?");
                return QStringLiteral("%1 (%2,%3)").arg(id).arg(rect.x()).arg(rect.y());
            }();

            if (needsName(role) && name.isEmpty())
                report(QStringLiteral("unnamed %1 at %2").arg(roleName(role), where));
            if (needsFocus(role) && !state.focusable && !state.disabled)
                report(QStringLiteral("not keyboard-focusable: %1").arg(name.isEmpty() ? where : name));
            if (role == QAccessible::ListItem && name.isEmpty())
                report(QStringLiteral("unnamed ListItem at %1").arg(where));
        }

        const int count = iface->childCount();
        for (int i = 0; i < count; ++i)
            visit(iface->child(i), depth + 1);
    }
};

} // namespace

int runA11yCheck(QQuickWindow* window, QTextStream& out)
{
    QAccessible::setActive(true);
    Walker walker{out, {}, 0};
    if (window)
        walker.visit(QAccessible::queryAccessibleInterface(window), 0);
    out << "a11y check: " << walker.problems << " problems\n";
    out.flush();
    return walker.problems;
}

} // namespace holotext
