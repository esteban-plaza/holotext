#pragma once

#include <QEvent>
#include <QMouseEvent>
#include <QObject>

// The mouse's back/forward side buttons drive the app's history, wherever the pointer is.
// Caught application-wide so the web view and the PDF view don't handle them first.
class NavButtonFilter : public QObject {
    Q_OBJECT

public:
    explicit NavButtonFilter(QObject* parent = nullptr) : QObject(parent) {}

    bool eventFilter(QObject*, QEvent* e) override
    {
        if (e->type() != QEvent::MouseButtonPress && e->type() != QEvent::MouseButtonRelease
            && e->type() != QEvent::MouseButtonDblClick)
            return false;
        const Qt::MouseButton button = static_cast<QMouseEvent*>(e)->button();
        if (button != Qt::BackButton && button != Qt::ForwardButton)
            return false;
        if (e->type() == QEvent::MouseButtonPress)
            emit navigate(button == Qt::BackButton ? -1 : 1);
        return true;
    }

signals:
    void navigate(int direction);
};
