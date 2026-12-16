#pragma once

#include <QList>
#include <QString>
#include <QStringList>
#include <QUrl>

namespace holotext::core {

inline constexpr int kMaxRecents = 8;

// Zoom levels, ascending.
const QList<double>& zoomSteps();
// Next zoom step up (direction > 0), down (< 0), or 100% (0).
double nextZoom(double current, int direction);

// Suffix without the dot, case-insensitive. Includes plain .txt.
bool isMarkdownSuffix(const QString& suffix);
// Like isMarkdownSuffix, but without .txt (used by the folder list).
bool isListedSuffix(const QString& suffix);

// Puts path first, drops older copies of it, keeps at most limit entries.
QStringList pushRecent(const QStringList& recents, const QString& path, int limit = kMaxRecents);
// Folder path with the home directory shortened to "~".
QString displayDir(const QString& folder, const QString& home);
// Absolute paths of the listed Markdown files in folder, sorted by name; empty on error.
QStringList listMarkdownFiles(const QString& folder);

// Parent index of each heading (-1 for top level), given the heading levels.
QList<int> outlineParents(const QList<int>& levels);
// Nesting depth of each heading (top level = 0).
QList<int> outlineDepths(const QList<int>& levels);

struct LinkAction {
    enum Kind { Scroll, Open, External, Error, Ignore };
    Kind kind = Ignore;
    QString path;
    QString fragment;
    QString message;
};

// Decide what a clicked or navigated link does. currentPath is a canonical path or "".
LinkAction routeLink(const QUrl& url, const QString& currentPath);
// "scroll" "open" "external" "error" "ignore"
QString kindName(LinkAction::Kind k);

// Directory holding web/index.html, or "" if none is found.
QString resourceDir();

}  // namespace holotext::core
