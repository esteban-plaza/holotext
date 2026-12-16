#include "history.h"

#include <QFileInfo>

namespace core = holotext::core;

namespace {

QString labelFor(const core::NavHistory::Entry* e)
{
    if (!e)
        return QString();
    if (e->path.isEmpty())
        return QStringLiteral("Start page");
    return QFileInfo(e->path).fileName();
}

bool entryExists(const core::NavHistory::Entry& e)
{
    return e.path.isEmpty() || QFileInfo(e.path).isFile();
}

}  // namespace

History::History(QObject* parent) : QObject(parent) {}

bool History::canBack() const
{
    return m_history.canBack();
}

bool History::canForward() const
{
    return m_history.canForward();
}

QString History::backLabel() const
{
    return labelFor(m_history.peekBack());
}

QString History::forwardLabel() const
{
    return labelFor(m_history.peekForward());
}

void History::visit(const QString& path, const QVariantMap& state)
{
    m_history.visit({path, state});
    emit changed();
}

void History::setCurrentState(const QVariantMap& state)
{
    m_history.setCurrentState(state);
    emit changed();
}

QVariantMap History::back()
{
    QStringList skippedPaths;
    const auto entry = m_history.back(entryExists, &skippedPaths);
    for (const QString& p : std::as_const(skippedPaths))
        emit skipped(QFileInfo(p).fileName());
    emit changed();

    QVariantMap out;
    if (entry) {
        out["path"] = entry->path;
        out["state"] = entry->state;
    }
    return out;
}

QVariantMap History::forward()
{
    QStringList skippedPaths;
    const auto entry = m_history.forward(entryExists, &skippedPaths);
    for (const QString& p : std::as_const(skippedPaths))
        emit skipped(QFileInfo(p).fileName());
    emit changed();

    QVariantMap out;
    if (entry) {
        out["path"] = entry->path;
        out["state"] = entry->state;
    }
    return out;
}

QString History::currentPath() const
{
    const core::NavHistory::Entry* e = m_history.current();
    return e ? e->path : QString();
}
