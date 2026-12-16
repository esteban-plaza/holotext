#pragma once

#include <QEvent>
#include <QObject>
#include <QStringList>
#include <QtGui/qevent.h>

// Catches macOS Finder "open file" events and queues them until the window is ready.
class FileOpenFilter : public QObject {
    Q_OBJECT

public:
    explicit FileOpenFilter(QObject* parent = nullptr) : QObject(parent) {}

    bool eventFilter(QObject*, QEvent* e) override
    {
        if (e->type() != QEvent::FileOpen)
            return false;
        const QString path = static_cast<QFileOpenEvent*>(e)->file();
        if (m_ready)
            emit fileOpened(path);
        else
            m_pending << path;
        return true;
    }

    void setReady()
    {
        m_ready = true;
        const QStringList pending = m_pending;
        m_pending.clear();
        for (const QString& path : pending)
            emit fileOpened(path);
    }

signals:
    void fileOpened(const QString& path);

private:
    bool m_ready = false;
    QStringList m_pending;
};
