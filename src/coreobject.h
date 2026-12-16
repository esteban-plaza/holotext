#pragma once

#include <QObject>
#include <QColor>
#include <QUrl>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

// QML singleton `Core`: thin wrapper over holotext::core for QML.
class CoreObject : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Core)
    QML_SINGLETON

    Q_PROPERTY(QUrl webIndexUrl READ webIndexUrl CONSTANT)
    Q_PROPERTY(QString showcasePath READ showcasePath CONSTANT)
    Q_PROPERTY(QUrl appIconUrl READ appIconUrl CONSTANT)
    Q_PROPERTY(bool platformMac READ platformMac CONSTANT)
    Q_PROPERTY(bool platformWindows READ platformWindows CONSTANT)
    Q_PROPERTY(bool platformGlass READ platformGlass CONSTANT)
    Q_PROPERTY(bool fluent READ fluent CONSTANT)
    Q_PROPERTY(QColor systemAccent READ systemAccent CONSTANT)
    Q_PROPERTY(QString version READ version CONSTANT)

public:
    explicit CoreObject(QObject* parent = nullptr);

    QUrl webIndexUrl() const;
    QString showcasePath() const;
    QUrl appIconUrl() const;
    bool platformMac() const;
    bool platformWindows() const;
    // A native translucent backdrop exists: macOS, or Windows 11 22H2+ (Mica).
    bool platformGlass() const;
    // Fluent chrome: always on Windows; elsewhere only in HOLOTEXT_FLUENT_PREVIEW builds run with HOLOTEXT_FLUENT=1.
    static bool fluent();
    QColor systemAccent() const;
    QString version() const;

    Q_INVOKABLE double nextZoom(double current, int direction) const;
    Q_INVOKABLE QString displayDir(const QString& folder) const;
    Q_INVOKABLE QVariantList outlineDepths(const QVariantList& levels) const;
    Q_INVOKABLE QVariantList flattenTree(QObject* model) const;
    Q_INVOKABLE QString toLocalFile(const QVariant& urlOrPath) const;
    Q_INVOKABLE QUrl fromLocalFile(const QString& path) const;
    Q_INVOKABLE QString withSuffix(const QString& path, const QString& suffix) const;
    // macOS: the native window material follows the app theme. No-op elsewhere.
    Q_INVOKABLE void setWindowDark(QObject* window, bool dark) const;

private:
    QUrl m_webIndexUrl;
    QString m_showcasePath;
    QUrl m_appIconUrl;
};
