#include "document.h"

#include "core.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QUrl>

namespace core = holotext::core;

Document::Document(QObject* parent) : QObject(parent)
{
    m_reloadTimer.setSingleShot(true);
    m_reloadTimer.setInterval(120);
    connect(&m_reloadTimer, &QTimer::timeout, this, [this] {
        reload(true);
        emit reloaded();
    });
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &Document::onFileChanged);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &Document::onDirectoryChanged);
}

QString Document::fileName() const
{
    return m_path.isEmpty() ? QString() : QFileInfo(m_path).fileName();
}

QString Document::dirLabel() const
{
    if (m_path.isEmpty())
        return QString();
    return core::displayDir(QFileInfo(m_path).absolutePath(), QDir::homePath());
}

QString Document::folderName() const
{
    if (m_path.isEmpty())
        return QString();
    const QString name = QFileInfo(QFileInfo(m_path).absolutePath()).fileName();
    return name.isEmpty() ? QStringLiteral("/") : name;
}

QString Document::kind() const
{
    if (m_path.isEmpty())
        return QString();
    return core::isPdfSuffix(QFileInfo(m_path).suffix()) ? QStringLiteral("pdf") : QStringLiteral("markdown");
}

QUrl Document::fileUrl() const
{
    return m_path.isEmpty() ? QUrl() : QUrl::fromLocalFile(m_path);
}

QStringList Document::recents() const
{
    QStringList out;
    const QStringList stored = m_settings.value("recent").toStringList();
    for (const QString& p : stored) {
        if (QFileInfo(p).isFile())
            out << p;
    }
    return out;
}

QString Document::showcasePath() const
{
    return core::resourceDir() + "/samples/showcase.md";
}

bool Document::open(const QString& pathOrUrl, const QString& fragment)
{
    QString path = pathOrUrl.startsWith("file:") ? QUrl(pathOrUrl).toLocalFile() : pathOrUrl;
    if (path.startsWith("~/"))
        path = QDir::homePath() + path.mid(1);

    QFileInfo fi(path);
    if (!fi.isFile()) {
        emit error("File not found: " + fi.fileName());
        return false;
    }

    const QString canonical = fi.canonicalFilePath();
    if (!m_watcher.files().isEmpty())
        m_watcher.removePaths(m_watcher.files());
    if (!m_watcher.directories().isEmpty())
        m_watcher.removePaths(m_watcher.directories());
    m_watcher.addPath(canonical);
    m_watcher.addPath(QFileInfo(canonical).absolutePath());

    m_path = canonical;
    if (canonical != QFileInfo(showcasePath()).canonicalFilePath()) {
        const QStringList old = m_settings.value("recent").toStringList();
        m_settings.setValue("recent", core::pushRecent(old, canonical));
        emit recentsChanged();
    }

    rebuildFiles();
    emit changed();

    if (core::isPdfSuffix(fi.suffix())) {
        emit pdfLoaded(false);
        return true;
    }

    QString text;
    if (!readCurrent(text))
        return false;
    const QString baseUrl = QUrl::fromLocalFile(QFileInfo(m_path).absolutePath() + "/").toString();
    emit loaded(text, baseUrl, false, fragment);
    return true;
}

void Document::reload(bool keepScroll)
{
    if (m_path.isEmpty())
        return;
    if (core::isPdfSuffix(QFileInfo(m_path).suffix())) {
        emit pdfLoaded(keepScroll);
        return;
    }
    QString text;
    if (!readCurrent(text))
        return;
    const QString baseUrl = QUrl::fromLocalFile(QFileInfo(m_path).absolutePath() + "/").toString();
    emit loaded(text, baseUrl, keepScroll, QString());
}

void Document::close()
{
    if (!m_watcher.files().isEmpty())
        m_watcher.removePaths(m_watcher.files());
    if (!m_watcher.directories().isEmpty())
        m_watcher.removePaths(m_watcher.directories());
    m_path.clear();
    m_files.clear();
    emit changed();
    emit closed();
}

QVariantMap Document::route(const QString& href) const
{
    const core::LinkAction a = core::routeLink(QUrl(href), m_path);
    QVariantMap out;
    out["kind"] = core::kindName(a.kind);
    out["path"] = a.path;
    out["fragment"] = a.fragment;
    out["message"] = a.message;
    return out;
}

void Document::copyText(const QString& text)
{
    QGuiApplication::clipboard()->setText(text);
}

void Document::onFileChanged(const QString& p)
{
    if (p != m_path)
        return;
    // Editors often save by replace/rename, which drops the watch; re-arm it.
    if (!m_watcher.files().contains(m_path) && QFileInfo::exists(m_path))
        m_watcher.addPath(m_path);
    m_reloadTimer.start();
}

void Document::onDirectoryChanged()
{
    rebuildFiles();
    emit changed();
}

bool Document::readCurrent(QString& text)
{
    QFile file(m_path);
    if (!file.open(QIODevice::ReadOnly)) {
        emit error("Cannot read file: " + file.errorString());
        return false;
    }
    text = QString::fromUtf8(file.readAll());
    return true;
}

void Document::rebuildFiles()
{
    m_files.clear();
    if (m_path.isEmpty())
        return;
    const QStringList paths = core::listMarkdownFiles(QFileInfo(m_path).absolutePath());
    for (const QString& p : paths) {
        QVariantMap entry;
        entry["name"] = QFileInfo(p).fileName();
        entry["path"] = p;
        entry["current"] = (p == m_path);
        m_files.append(entry);
    }
}
