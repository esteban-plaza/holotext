#include "coreobject.h"

#include <QQuickWindow>

#ifdef Q_OS_MACOS
#include "macglass.h"
#endif
#ifdef Q_OS_WIN
#include "winmica.h"
#endif

#include <QGuiApplication>
#include <QAccessibilityHints>
#include <QOperatingSystemVersion>
#include <QPalette>
#include <QStyleHints>

#include "core.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>

#include <optional>

namespace {

// HOLOTEXT_<NAME>=1 forces a flag on, =0 forces it off; any other value (or unset) leaves it to the OS.
std::optional<bool> envOverride(const char* name)
{
    const QByteArray value = qgetenv(name);
    if (value == "1")
        return true;
    if (value == "0")
        return false;
    return std::nullopt;
}

} // namespace

CoreObject::CoreObject(QObject* parent)
    : QObject(parent)
{
    const QString dir = holotext::core::resourceDir();
    m_webIndexUrl = QUrl::fromLocalFile(dir + "/web/index.html");
    m_showcasePath = dir + "/samples/showcase.md";
    m_appIconUrl = QUrl::fromLocalFile(dir + "/icons/holotext.svg");

#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    if (QStyleHints* hints = QGuiApplication::styleHints()) {
        if (const QAccessibilityHints* a11y = hints->accessibility())
            connect(a11y, &QAccessibilityHints::contrastPreferenceChanged, this, &CoreObject::accessibilityChanged);
    }
#endif
#ifdef Q_OS_MACOS
    holotext::observeMacAccessibility([this] { emit accessibilityChanged(); });
#endif
}

bool CoreObject::reduceMotion() const
{
    if (const auto forced = envOverride("HOLOTEXT_REDUCE_MOTION"))
        return *forced;
#if defined(Q_OS_MACOS)
    return holotext::macReduceMotion();
#elif defined(Q_OS_WIN)
    return holotext::winReduceMotion();
#else
    return false;
#endif
}

bool CoreObject::increaseContrast() const
{
    if (const auto forced = envOverride("HOLOTEXT_INCREASE_CONTRAST"))
        return *forced;
    bool highContrast = false;
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    if (QStyleHints* hints = QGuiApplication::styleHints()) {
        if (const QAccessibilityHints* a11y = hints->accessibility())
            highContrast = a11y->contrastPreference() == Qt::ContrastPreference::HighContrast;
    }
#endif
#ifdef Q_OS_MACOS
    return highContrast || holotext::macIncreaseContrast();
#else
    return highContrast;
#endif
}

bool CoreObject::reduceTransparency() const
{
    if (const auto forced = envOverride("HOLOTEXT_REDUCE_TRANSPARENCY"))
        return *forced;
#if defined(Q_OS_MACOS)
    return holotext::macReduceTransparency();
#elif defined(Q_OS_WIN)
    return holotext::winReduceTransparency();
#else
    return false;
#endif
}

QString CoreObject::nativeShortcut(const QString& portable) const
{
    return holotext::core::nativeShortcut(portable);
}

QUrl CoreObject::webIndexUrl() const
{
    return m_webIndexUrl;
}

QString CoreObject::showcasePath() const
{
    return m_showcasePath;
}

QUrl CoreObject::appIconUrl() const
{
    return m_appIconUrl;
}

bool CoreObject::platformWindows() const
{
#ifdef Q_OS_WIN
    return true;
#else
    return false;
#endif
}

bool CoreObject::platformGlass() const
{
#if defined(Q_OS_MACOS)
    return true;
#elif defined(Q_OS_WIN)
    return holotext::micaAvailable();
#else
    return false;
#endif
}

bool CoreObject::fluent()
{
#if defined(Q_OS_WIN)
    return true;
#elif defined(HOLOTEXT_FLUENT_PREVIEW)
    return qEnvironmentVariableIsSet("HOLOTEXT_FLUENT");
#else
    return false;
#endif
}

QColor CoreObject::systemAccent() const
{
    const QColor c = QGuiApplication::palette().color(QPalette::Accent);
    return c.isValid() ? c : QColor("#0067c0");
}

bool CoreObject::platformMac() const
{
#ifdef Q_OS_MACOS
    return true;
#else
    return false;
#endif
}

QString CoreObject::version() const
{
    return QCoreApplication::applicationVersion();
}

double CoreObject::nextZoom(double current, int direction) const
{
    return holotext::core::nextZoom(current, direction);
}

QString CoreObject::displayDir(const QString& folder) const
{
    return holotext::core::displayDir(folder, QDir::homePath());
}

QVariantList CoreObject::outlineDepths(const QVariantList& levels) const
{
    QList<int> ints;
    ints.reserve(levels.size());
    for (const QVariant& v : levels)
        ints << v.toInt();

    QVariantList out;
    for (int depth : holotext::core::outlineDepths(ints))
        out << depth;
    return out;
}

QVariantList CoreObject::flattenTree(QObject* model) const
{
    return holotext::core::flattenTree(qobject_cast<QAbstractItemModel*>(model));
}

QString CoreObject::toLocalFile(const QVariant& urlOrPath) const
{
    if (urlOrPath.typeId() == QMetaType::QUrl)
        return urlOrPath.toUrl().toLocalFile();
    const QString text = urlOrPath.toString();
    if (text.startsWith("file:"))
        return QUrl(text).toLocalFile();
    return text;
}

QUrl CoreObject::fromLocalFile(const QString& path) const
{
    return QUrl::fromLocalFile(path);
}

QString CoreObject::withSuffix(const QString& path, const QString& suffix) const
{
    const QFileInfo fi(path);
    return fi.path() + "/" + fi.completeBaseName() + "." + suffix;
}

void CoreObject::setWindowDark(QObject* window, bool dark) const
{
#ifdef Q_OS_MACOS
    holotext::setMacDarkAppearance(qobject_cast<QQuickWindow*>(window), dark);
#elif defined(Q_OS_WIN)
    holotext::setWinDarkMode(qobject_cast<QQuickWindow*>(window), dark);
#else
    Q_UNUSED(window);
    Q_UNUSED(dark);
#endif
}
