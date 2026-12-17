#pragma once

#include <QAbstractItemModel>
#include <QList>
#include <QString>
#include <QStringList>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>

#include <functional>
#include <optional>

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
// PDF suffix, case-insensitive.
bool isPdfSuffix(const QString& suffix);

// Puts path first, drops older copies of it, keeps at most limit entries.
QStringList pushRecent(const QStringList& recents, const QString& path, int limit = kMaxRecents);
// Folder path with the home directory shortened to "~".
QString displayDir(const QString& folder, const QString& home);
// Shortcut as this platform spells it: "⌘B" on macOS, "Ctrl+B" elsewhere. Empty in, empty out.
QString nativeShortcut(const QString& portable);
// Absolute paths of the listed Markdown and PDF files in folder, sorted by name; empty on error.
QStringList listMarkdownFiles(const QString& folder);

// Depth-first rows of a tree model (column 0). Each entry is a QVariantMap with every role in
// model->roleNames() (key = role name, e.g. "title", "page") plus "depth" (0 for top-level rows).
QVariantList flattenTree(const QAbstractItemModel* model);

// Back/forward history of what the window showed (documents and the start page).
class NavHistory {
public:
    struct Entry {
        QString path;        // canonical file path; "" = the start page
        QVariantMap state;   // where the reader was (opaque here)
    };
    explicit NavHistory(int limit = 50);

    // Navigating somewhere new: forward entries are dropped, e becomes current.
    // If e.path equals the current entry's path and e.state equals its state, nothing changes.
    // Beyond `limit` entries the oldest is dropped.
    void visit(const Entry& e);
    // Updates the state of the current entry (no-op when empty).
    void setCurrentState(const QVariantMap& state);

    bool canBack() const;
    bool canForward() const;
    // Moves one step and returns the new current entry. Entries for which isValid returns false are
    // removed and skipped (their paths are appended to *skipped when given). Returns std::nullopt and
    // stays put when no valid entry exists in that direction.
    std::optional<Entry> back(const std::function<bool(const Entry&)>& isValid = {}, QStringList* skipped = nullptr);
    std::optional<Entry> forward(const std::function<bool(const Entry&)>& isValid = {}, QStringList* skipped = nullptr);

    const Entry* current() const;     // nullptr when empty
    const Entry* peekBack() const;    // entry back() would try first, or nullptr
    const Entry* peekForward() const;
    int size() const;
    int index() const;                // -1 when empty
private:
    QList<Entry> m_entries;
    int m_index = -1;
    int m_limit;
};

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
