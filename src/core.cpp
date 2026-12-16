#include "core.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>

#include <algorithm>

namespace holotext::core {

namespace {

const QStringList& markdownSuffixes()
{
    static const QStringList suffixes{"md", "markdown", "mdown", "mkd", "mkdn", "mdx", "txt"};
    return suffixes;
}

const QStringList& listedSuffixes()
{
    static const QStringList suffixes{"md", "markdown", "mdown", "mkd", "mkdn", "mdx"};
    return suffixes;
}

bool isExternalScheme(const QString& scheme)
{
    static const QStringList schemes{"http", "https", "mailto", "file"};
    return schemes.contains(scheme);
}

}  // namespace

const QList<double>& zoomSteps()
{
    static const QList<double> steps{0.5, 0.67, 0.75, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0};
    return steps;
}

double nextZoom(double current, int direction)
{
    const QList<double>& steps = zoomSteps();
    if (direction == 0)
        return 1.0;
    if (direction > 0) {
        for (double s : steps) {
            if (s > current + 1e-3)
                return s;
        }
        return steps.last();
    }
    for (auto it = steps.crbegin(); it != steps.crend(); ++it) {
        if (*it < current - 1e-3)
            return *it;
    }
    return steps.first();
}

bool isMarkdownSuffix(const QString& suffix)
{
    return markdownSuffixes().contains(suffix, Qt::CaseInsensitive);
}

bool isListedSuffix(const QString& suffix)
{
    return listedSuffixes().contains(suffix, Qt::CaseInsensitive);
}

QStringList pushRecent(const QStringList& recents, const QString& path, int limit)
{
    QStringList out{path};
    for (const QString& r : recents) {
        if (r != path)
            out << r;
    }
    if (out.size() > limit)
        out.resize(std::max(0, limit));
    return out;
}

QString displayDir(const QString& folder, const QString& home)
{
    QString h = home;
    while (h.endsWith(u'/'))
        h.chop(1);
    if (folder == h || folder.startsWith(h + u'/'))
        return "~" + folder.mid(h.size());
    return folder;
}

QStringList listMarkdownFiles(const QString& folder)
{
    QFileInfoList entries;
    for (const QFileInfo& fi : QDir(folder).entryInfoList(QDir::Files)) {
        if (isListedSuffix(fi.suffix()))
            entries << fi;
    }
    std::stable_sort(entries.begin(), entries.end(), [](const QFileInfo& a, const QFileInfo& b) {
        return a.fileName().toLower() < b.fileName().toLower();
    });
    QStringList paths;
    paths.reserve(entries.size());
    for (const QFileInfo& fi : std::as_const(entries))
        paths << fi.absoluteFilePath();
    return paths;
}

QList<int> outlineParents(const QList<int>& levels)
{
    QList<int> parents;
    parents.reserve(levels.size());
    QList<int> stack;  // indices of open headings
    for (int i = 0; i < levels.size(); ++i) {
        while (!stack.isEmpty() && levels[stack.last()] >= levels[i])
            stack.removeLast();
        parents.append(stack.isEmpty() ? -1 : stack.last());
        stack.append(i);
    }
    return parents;
}

QList<int> outlineDepths(const QList<int>& levels)
{
    const QList<int> parents = outlineParents(levels);
    QList<int> depths(parents.size(), 0);
    for (int i = 0; i < parents.size(); ++i)
        depths[i] = parents[i] < 0 ? 0 : depths[parents[i]] + 1;
    return depths;
}

LinkAction routeLink(const QUrl& url, const QString& currentPath)
{
    const QString scheme = url.scheme().toLower();
    const QString fragment = url.fragment(QUrl::FullyDecoded);

    if (scheme == u"file") {
        const QFileInfo fi(url.toLocalFile());
        if (fi.isFile() && isMarkdownSuffix(fi.suffix())) {
            const QString canonical = fi.canonicalFilePath();
            LinkAction action;
            if (!currentPath.isEmpty() && canonical == currentPath && !fragment.isEmpty()) {
                action.kind = LinkAction::Scroll;
                action.fragment = fragment;
            } else {
                action.kind = LinkAction::Open;
                action.path = canonical;
                action.fragment = fragment;
            }
            return action;
        }
        if (!fi.exists()) {
            LinkAction action;
            action.kind = LinkAction::Error;
            action.message = "Not found: " + fi.fileName();
            return action;
        }
        if (fi.isDir()) {
            LinkAction action;
            action.kind = LinkAction::Error;
            action.message = "Folders can't be opened";
            return action;
        }
    }

    LinkAction action;
    action.kind = isExternalScheme(scheme) ? LinkAction::External : LinkAction::Ignore;
    return action;
}

QString kindName(LinkAction::Kind k)
{
    switch (k) {
    case LinkAction::Scroll:
        return "scroll";
    case LinkAction::Open:
        return "open";
    case LinkAction::External:
        return "external";
    case LinkAction::Error:
        return "error";
    case LinkAction::Ignore:
        break;
    }
    return "ignore";
}

QString resourceDir()
{
    QStringList candidates;
    candidates << qEnvironmentVariable("HOLOTEXT_DATA_DIR");
    const QString appDir = QCoreApplication::applicationDirPath();
    candidates << appDir + "/../Resources" << appDir + "/../share/holotext" << appDir + "/data";
#ifdef HOLOTEXT_SOURCE_DATA_DIR
    candidates << QString::fromUtf8(HOLOTEXT_SOURCE_DATA_DIR);
#endif

    for (const QString& candidate : std::as_const(candidates)) {
        if (candidate.isEmpty())
            continue;
        if (QFileInfo::exists(candidate + "/web/index.html"))
            return QDir::cleanPath(candidate);
    }
    return {};
}

}  // namespace holotext::core
