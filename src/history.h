#pragma once

#include "core.h"

#include <QObject>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// Back/forward history of what the window showed (documents and the start page).
class History : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool canBack READ canBack NOTIFY changed)
    Q_PROPERTY(bool canForward READ canForward NOTIFY changed)
    Q_PROPERTY(QString backLabel READ backLabel NOTIFY changed)       // file name of peekBack(), "Start page" for "", "" if none
    Q_PROPERTY(QString forwardLabel READ forwardLabel NOTIFY changed)
public:
    explicit History(QObject* parent = nullptr);
    bool canBack() const; bool canForward() const;
    QString backLabel() const; QString forwardLabel() const;

    Q_INVOKABLE void visit(const QString& path, const QVariantMap& state = {});
    Q_INVOKABLE void setCurrentState(const QVariantMap& state);
    // {"path": QString, "state": QVariantMap} of the new current entry, or an empty map when there is none.
    // Entries whose file no longer exists (non-empty path, !QFileInfo(path).isFile()) are skipped and dropped;
    // skipped(fileName) is emitted for each.
    Q_INVOKABLE QVariantMap back();
    Q_INVOKABLE QVariantMap forward();
    Q_INVOKABLE QString currentPath() const;   // "" when empty or on the start page
signals:
    void changed();
    void skipped(QString fileName);
private:
    holotext::core::NavHistory m_history;
};
