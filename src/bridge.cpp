#include "bridge.h"

#include <QClipboard>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

Bridge::Bridge(QObject* parent) : QObject(parent) {}

void Bridge::pageReady()
{
    emit ready();
}

void Bridge::outlineReady(const QString& json)
{
    emit outline(QJsonDocument::fromJson(json.toUtf8()).array().toVariantList());
}

void Bridge::statsReady(const QString& json)
{
    emit stats(QJsonDocument::fromJson(json.toUtf8()).object().toVariantMap());
}

void Bridge::activeHeading(const QString& id)
{
    emit active(id);
}

void Bridge::openLink(const QString& href)
{
    emit link(href);
}

void Bridge::copyText(const QString& text)
{
    QGuiApplication::clipboard()->setText(text);
}

void Bridge::requestOpen()
{
    emit openRequested();
}

void Bridge::openPath(const QString& path)
{
    emit pathRequested(path);
}

void Bridge::openSample()
{
    emit sampleRequested();
}

void Bridge::viewStateChanged(const QString& json)
{
    emit viewState(QJsonDocument::fromJson(json.toUtf8()).object().toVariantMap());
}

void Bridge::anchorJump(const QString& id)
{
    emit anchorRequested(id);
}
