#include "coreobject.h"

#include <QQuickWindow>

#ifdef Q_OS_MACOS
#include "macglass.h"
#endif
#ifdef Q_OS_WIN
#include "winmica.h"
#endif

#include <QGuiApplication>
#include <QOperatingSystemVersion>
#include <QPalette>

#include "core.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>

CoreObject::CoreObject(QObject* parent)
    : QObject(parent)
{
    const QString dir = holotext::core::resourceDir();
    m_webIndexUrl = QUrl::fromLocalFile(dir + "/web/index.html");
    m_showcasePath = dir + "/samples/showcase.md";
    m_appIconUrl = QUrl::fromLocalFile(dir + "/icons/holotext.svg");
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
