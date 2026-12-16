#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// The QWebChannel object the page talks to as `bridge`.
class Bridge : public QObject {
    Q_OBJECT
    QML_ELEMENT

public:
    explicit Bridge(QObject* parent = nullptr);

signals:
    void ready();
    void outline(QVariantList heads);
    void stats(QVariantMap s);
    void active(QString id);
    void link(QString href);
    void openRequested();
    void pathRequested(QString path);
    void sampleRequested();
    void viewState(QVariantMap state);
    void anchorRequested(QString id);

public slots:
    void pageReady();
    void outlineReady(const QString& json);
    void statsReady(const QString& json);
    void activeHeading(const QString& id);
    void openLink(const QString& href);
    void copyText(const QString& text);
    void requestOpen();
    void openPath(const QString& path);
    void openSample();
    void viewStateChanged(const QString& json);
    void anchorJump(const QString& id);
};
