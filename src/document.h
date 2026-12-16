#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QSettings>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// The open Markdown document: file watching, recents and the folder listing.
class Document : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString path READ path NOTIFY changed)
    Q_PROPERTY(QString fileName READ fileName NOTIFY changed)
    Q_PROPERTY(QString dirLabel READ dirLabel NOTIFY changed)
    Q_PROPERTY(QString folderName READ folderName NOTIFY changed)
    Q_PROPERTY(bool hasDocument READ hasDocument NOTIFY changed)
    Q_PROPERTY(QVariantList files READ files NOTIFY changed)
    Q_PROPERTY(QStringList recents READ recents NOTIFY recentsChanged)
    Q_PROPERTY(QString showcasePath READ showcasePath CONSTANT)

public:
    explicit Document(QObject* parent = nullptr);

    QString path() const { return m_path; }
    QString fileName() const;
    QString dirLabel() const;
    QString folderName() const;
    bool hasDocument() const { return !m_path.isEmpty(); }
    QVariantList files() const { return m_files; }
    QStringList recents() const;
    QString showcasePath() const;

    Q_INVOKABLE bool open(const QString& pathOrUrl, const QString& fragment = QString());
    Q_INVOKABLE void reload(bool keepScroll = true);
    Q_INVOKABLE void close();
    Q_INVOKABLE QVariantMap route(const QString& href) const;
    Q_INVOKABLE void copyText(const QString& text);

signals:
    void changed();
    void recentsChanged();
    void loaded(QString text, QString baseUrl, bool keepScroll, QString fragment);
    void error(QString message);
    void reloaded();
    void closed();

private slots:
    void onFileChanged(const QString& p);
    void onDirectoryChanged();

private:
    bool readCurrent(QString& text);
    void rebuildFiles();

    QString m_path;
    QFileSystemWatcher m_watcher{this};
    QTimer m_reloadTimer{this};
    QSettings m_settings{"holotext", "holotext"};
    QVariantList m_files;
};
