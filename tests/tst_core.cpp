#include <QtTest>

#include "core.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QStandardItem>
#include <QStandardItemModel>
#include <QTemporaryDir>
#include <QUrl>

using namespace holotext::core;

class TestCore : public QObject
{
    Q_OBJECT

private slots:
    void nextZoom_data();
    void nextZoom();
    void pushRecent_movesToFrontDedupesAndCaps();
    void displayDir_data();
    void displayDir();
    void listMarkdownFiles_filtersAndSorts();
    void listMarkdownFiles_includesPdf();
    void isPdfSuffix_caseInsensitive();
    void outlineParents_nestsByLevel();
    void outlineParents_withoutH1AndEmpty();
    void outlineDepths_nested();
    void outlineDepths_siblingsAndSkippedLevels();
    void outlineDepths_skippedLevel();

    void routeLink_otherMarkdownFileOpensWithFragment();
    void routeLink_sameFileWithFragmentScrolls();
    void routeLink_sameFileWithoutFragmentReopens();
    void routeLink_percentEncodedPathsAreDecoded();
    void routeLink_nonMarkdownFilesGoToDesktop();
    void routeLink_pdfOpens();
    void routeLink_missingFilesAndFoldersAreErrors();
    void routeLink_webAndMailLinksAreExternal_data();
    void routeLink_webAndMailLinksAreExternal();
    void routeLink_otherSchemesAreIgnored_data();
    void routeLink_otherSchemesAreIgnored();

    void flattenTree_depthFirstWithDepth();

    void navHistory_visitBackForward();
    void navHistory_sameEntryIgnored();
    void navHistory_setCurrentStateKept();
    void navHistory_limitDropsOldest();
    void navHistory_skipsInvalid();
    void navHistory_noValidStaysPut();

    void resourceDir_findsWebIndexFromEnvironment();

    void nativeShortcut_spelledForThePlatform();

private:
    static void writeFile(const QString& path, const QByteArray& data = "x");
    static QString canonicalRoot(const QTemporaryDir& tmp);
};

void TestCore::writeFile(const QString& path, const QByteArray& data)
{
    QFile f(path);
    QVERIFY(f.open(QIODevice::WriteOnly));
    f.write(data);
}

QString TestCore::canonicalRoot(const QTemporaryDir& tmp)
{
    // macOS temp dirs live behind a symlink; routeLink compares canonical paths.
    return QFileInfo(tmp.path()).canonicalFilePath();
}

void TestCore::nextZoom_data()
{
    QTest::addColumn<double>("current");
    QTest::addColumn<int>("direction");
    QTest::addColumn<double>("expected");

    QTest::newRow("up") << 1.0 << 1 << 1.1;
    QTest::newRow("down") << 1.0 << -1 << 0.9;
    QTest::newRow("reset") << 1.37 << 0 << 1.0;
    QTest::newRow("off-grid up snaps to next step") << 1.37 << 1 << 1.5;
    QTest::newRow("off-grid down snaps to previous step") << 1.37 << -1 << 1.25;
    QTest::newRow("clamps at top") << 3.0 << 1 << 3.0;
    QTest::newRow("clamps at bottom") << 0.5 << -1 << 0.5;
}

void TestCore::nextZoom()
{
    QFETCH(double, current);
    QFETCH(int, direction);
    QFETCH(double, expected);
    QCOMPARE(holotext::core::nextZoom(current, direction), expected);
}

void TestCore::pushRecent_movesToFrontDedupesAndCaps()
{
    QStringList recents;
    for (int i = 0; i < kMaxRecents; ++i)
        recents << QStringLiteral("/%1.md").arg(i);

    QStringList out = holotext::core::pushRecent(recents, "/5.md");
    QCOMPARE(out.first(), QStringLiteral("/5.md"));
    QCOMPARE(out.count(QStringLiteral("/5.md")), 1);
    QCOMPARE(out.size(), static_cast<qsizetype>(kMaxRecents));

    out = holotext::core::pushRecent(recents, "/new.md");
    QCOMPARE(out.first(), QStringLiteral("/new.md"));
    QVERIFY(!out.contains(QStringLiteral("/7.md")));
}

void TestCore::displayDir_data()
{
    QTest::addColumn<QString>("folder");
    QTest::addColumn<QString>("expected");

    QTest::newRow("under home") << QStringLiteral("/home/ana/docs") << QStringLiteral("~/docs");
    QTest::newRow("home itself") << QStringLiteral("/home/ana") << QStringLiteral("~");
    // Prefix of another user's home must not be shortened.
    QTest::newRow("other user with same prefix") << QStringLiteral("/home/anabel/docs")
                                                 << QStringLiteral("/home/anabel/docs");
    QTest::newRow("outside home") << QStringLiteral("/srv/notes") << QStringLiteral("/srv/notes");
}

void TestCore::displayDir()
{
    QFETCH(QString, folder);
    QFETCH(QString, expected);
    QCOMPARE(holotext::core::displayDir(folder, QStringLiteral("/home/ana")), expected);
}

void TestCore::listMarkdownFiles_filtersAndSorts()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString root = tmp.path();
    for (const char* name : {"b.md", "A.markdown", "c.txt", "d.py", "e.MDX"})
        writeFile(root + "/" + name);
    QVERIFY(QDir(root).mkdir("folder.md"));

    const QStringList files = holotext::core::listMarkdownFiles(root);
    QStringList names;
    for (const QString& f : files)
        names << QFileInfo(f).fileName();
    QCOMPARE(names, (QStringList{"A.markdown", "b.md", "e.MDX"}));
    QVERIFY(QFileInfo(files.first()).isAbsolute());

    QVERIFY(holotext::core::listMarkdownFiles(root + "/missing").isEmpty());
}

void TestCore::listMarkdownFiles_includesPdf()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString root = tmp.path();
    for (const char* name : {"b.md", "a.pdf", "c.txt", "d.png"})
        writeFile(root + "/" + name);

    const QStringList files = holotext::core::listMarkdownFiles(root);
    QCOMPARE(files, (QStringList{root + "/a.pdf", root + "/b.md"}));
}

void TestCore::isPdfSuffix_caseInsensitive()
{
    QVERIFY(isPdfSuffix("pdf"));
    QVERIFY(isPdfSuffix("PDF"));
    QVERIFY(!isPdfSuffix("md"));
    QVERIFY(!isPdfSuffix("pdfx"));
    QVERIFY(!isPdfSuffix(""));
}

void TestCore::outlineParents_nestsByLevel()
{
    const QList<int> levels{1, 2, 3, 3, 2, 4, 1, 2};
    QCOMPARE(holotext::core::outlineParents(levels), (QList<int>{-1, 0, 1, 1, 0, 4, -1, 6}));
}

void TestCore::outlineParents_withoutH1AndEmpty()
{
    QCOMPARE(holotext::core::outlineParents({2, 3, 2}), (QList<int>{-1, 0, -1}));
    QVERIFY(holotext::core::outlineParents({}).isEmpty());
}

void TestCore::outlineDepths_nested()
{
    QCOMPARE(holotext::core::outlineDepths({1, 2, 3, 2, 1}), (QList<int>{0, 1, 2, 1, 0}));
}

void TestCore::outlineDepths_siblingsAndSkippedLevels()
{
    QCOMPARE(holotext::core::outlineDepths({2, 2, 3}), (QList<int>{0, 0, 1}));
}

void TestCore::outlineDepths_skippedLevel()
{
    QCOMPARE(holotext::core::outlineDepths({1, 3, 2}), (QList<int>{0, 1, 1}));
}

void TestCore::routeLink_otherMarkdownFileOpensWithFragment()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString docs = canonicalRoot(tmp);
    writeFile(docs + "/a.md");
    writeFile(docs + "/b.md");

    QUrl url = QUrl::fromLocalFile(docs + "/b.md");
    url.setFragment(QStringLiteral("intro"));
    const LinkAction action = holotext::core::routeLink(url, docs + "/a.md");
    QCOMPARE(action.kind, LinkAction::Open);
    QCOMPARE(action.path, docs + "/b.md");
    QCOMPARE(action.fragment, QStringLiteral("intro"));
}

void TestCore::routeLink_sameFileWithFragmentScrolls()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString docs = canonicalRoot(tmp);
    writeFile(docs + "/a.md");

    const QUrl url(QUrl::fromLocalFile(docs).toString(QUrl::FullyEncoded) + QStringLiteral("/a.md#sec%20two"));
    const LinkAction action = holotext::core::routeLink(url, docs + "/a.md");
    QCOMPARE(action.kind, LinkAction::Scroll);
    QCOMPARE(action.fragment, QStringLiteral("sec two"));
}

void TestCore::routeLink_sameFileWithoutFragmentReopens()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString docs = canonicalRoot(tmp);
    writeFile(docs + "/a.md");

    const QUrl url = QUrl::fromLocalFile(docs + "/a.md");
    QCOMPARE(holotext::core::routeLink(url, docs + "/a.md").kind, LinkAction::Open);
}

void TestCore::routeLink_percentEncodedPathsAreDecoded()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString docs = canonicalRoot(tmp);
    writeFile(docs + "/with space.md");

    const QUrl url(QUrl::fromLocalFile(docs).toString(QUrl::FullyEncoded) + QStringLiteral("/with%20space.md"));
    const LinkAction action = holotext::core::routeLink(url, QString());
    QCOMPARE(action.kind, LinkAction::Open);
    QCOMPARE(action.path, docs + "/with space.md");
}

void TestCore::routeLink_nonMarkdownFilesGoToDesktop()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString docs = canonicalRoot(tmp);
    writeFile(docs + "/pic.png", QByteArray("\x89PNG", 4));

    const QUrl url = QUrl::fromLocalFile(docs + "/pic.png");
    QCOMPARE(holotext::core::routeLink(url, QString()).kind, LinkAction::External);
}

void TestCore::routeLink_pdfOpens()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString docs = canonicalRoot(tmp);
    writeFile(docs + "/x.pdf", "%PDF-1.4");

    QUrl url = QUrl::fromLocalFile(docs + "/x.pdf");
    url.setFragment(QStringLiteral("page2"));
    const LinkAction action = holotext::core::routeLink(url, QString());
    QCOMPARE(action.kind, LinkAction::Open);
    QCOMPARE(action.path, docs + "/x.pdf");
    QVERIFY(action.fragment.isEmpty());
}

void TestCore::routeLink_missingFilesAndFoldersAreErrors()
{
    QTemporaryDir tmp;
    QVERIFY(tmp.isValid());
    const QString docs = canonicalRoot(tmp);
    QVERIFY(QDir(docs).mkdir("sub"));

    const LinkAction missing = holotext::core::routeLink(QUrl::fromLocalFile(docs + "/nope.md"), QString());
    QCOMPARE(missing.kind, LinkAction::Error);
    QCOMPARE(missing.message, QStringLiteral("Not found: nope.md"));

    const LinkAction folder = holotext::core::routeLink(QUrl::fromLocalFile(docs + "/sub"), QString());
    QCOMPARE(folder.kind, LinkAction::Error);
    QCOMPARE(folder.message, QStringLiteral("Folders can't be opened"));
}

void TestCore::routeLink_webAndMailLinksAreExternal_data()
{
    QTest::addColumn<QString>("href");

    QTest::newRow("https") << QStringLiteral("https://example.com/x");
    QTest::newRow("http") << QStringLiteral("http://a.b");
    QTest::newRow("mailto") << QStringLiteral("mailto:me@example.com");
}

void TestCore::routeLink_webAndMailLinksAreExternal()
{
    QFETCH(QString, href);
    QCOMPARE(holotext::core::routeLink(QUrl(href), QString()).kind, LinkAction::External);
}

void TestCore::routeLink_otherSchemesAreIgnored_data()
{
    QTest::addColumn<QString>("href");

    QTest::newRow("javascript") << QStringLiteral("javascript:alert(1)");
    QTest::newRow("data") << QStringLiteral("data:text/html,hi");
    QTest::newRow("ftp") << QStringLiteral("ftp://x/y");
}

void TestCore::routeLink_otherSchemesAreIgnored()
{
    QFETCH(QString, href);
    QCOMPARE(holotext::core::routeLink(QUrl(href), QString()).kind, LinkAction::Ignore);
}

void TestCore::flattenTree_depthFirstWithDepth()
{
    QStandardItemModel model;
    auto* a = new QStandardItem("A");
    auto* a2 = new QStandardItem("A2");
    a->appendRow(new QStandardItem("A1"));
    a->appendRow(a2);
    a2->appendRow(new QStandardItem("A2a"));
    model.appendRow(a);
    model.appendRow(new QStandardItem("B"));

    const QVariantList rows = flattenTree(&model);
    QStringList titles;
    QList<int> depths;
    for (const QVariant& v : rows) {
        const QVariantMap row = v.toMap();
        titles << row.value("display").toString();
        depths << row.value("depth").toInt();
    }
    QCOMPARE(titles, (QStringList{"A", "A1", "A2", "A2a", "B"}));
    QCOMPARE(depths, (QList<int>{0, 1, 1, 2, 0}));

    QVERIFY(flattenTree(nullptr).isEmpty());
}

void TestCore::navHistory_visitBackForward()
{
    NavHistory h;
    h.visit({"a", {}});
    h.visit({"b", {}});
    h.visit({"c", {}});
    auto back1 = h.back();
    QVERIFY(back1.has_value());
    QCOMPARE(back1->path, QStringLiteral("b"));
    auto back2 = h.back();
    QVERIFY(back2.has_value());
    QCOMPARE(back2->path, QStringLiteral("a"));
    QVERIFY(!h.canBack());
    auto fwd = h.forward();
    QVERIFY(fwd.has_value());
    QCOMPARE(fwd->path, QStringLiteral("b"));

    h.visit({"d", {}});
    QVERIFY(!h.canForward());
    QCOMPARE(h.size(), 3);
    QCOMPARE(h.index(), 2);
    QCOMPARE(h.current()->path, QStringLiteral("d"));
    QCOMPARE(h.peekBack()->path, QStringLiteral("b"));
}

void TestCore::navHistory_sameEntryIgnored()
{
    NavHistory h;
    h.visit({"a", {}});
    h.visit({"a", {}});
    QCOMPARE(h.size(), 1);
    h.visit({"a", QVariantMap{{"y", 1}}});
    QCOMPARE(h.size(), 2);
}

void TestCore::navHistory_setCurrentStateKept()
{
    NavHistory h;
    h.visit({"a", {}});
    h.setCurrentState(QVariantMap{{"y", 10}});
    h.visit({"b", {}});
    auto back = h.back();
    QVERIFY(back.has_value());
    QCOMPARE(back->state.value("y").toInt(), 10);
}

void TestCore::navHistory_limitDropsOldest()
{
    NavHistory h(3);
    h.visit({"a", {}});
    h.visit({"b", {}});
    h.visit({"c", {}});
    h.visit({"d", {}});
    QCOMPARE(h.size(), 3);
    QCOMPARE(h.back()->path, QStringLiteral("c"));
    QCOMPARE(h.back()->path, QStringLiteral("b"));
    QVERIFY(!h.canBack());
}

void TestCore::navHistory_skipsInvalid()
{
    NavHistory h;
    h.visit({"a", {}});
    h.visit({"b", {}});
    h.visit({"c", {}});
    const auto notB = [](const NavHistory::Entry& e) { return e.path != QStringLiteral("b"); };
    QStringList skipped;
    auto back = h.back(notB, &skipped);
    QVERIFY(back.has_value());
    QCOMPARE(back->path, QStringLiteral("a"));
    QCOMPARE(skipped, QStringList{"b"});
    QCOMPARE(h.size(), 2);

    auto fwd = h.forward(notB);
    QVERIFY(fwd.has_value());
    QCOMPARE(fwd->path, QStringLiteral("c"));
}

void TestCore::navHistory_noValidStaysPut()
{
    NavHistory h;
    h.visit({"a", {}});
    h.visit({"b", {}});
    const auto notA = [](const NavHistory::Entry& e) { return e.path != QStringLiteral("a"); };
    QVERIFY(!h.back(notA).has_value());
    QCOMPARE(h.current()->path, QStringLiteral("b"));
    QVERIFY(!h.canBack());
}

void TestCore::resourceDir_findsWebIndexFromEnvironment()
{
    const QString dataDir = QStringLiteral(HOLOTEXT_TEST_DATA_DIR);
    const QString previous = qEnvironmentVariable("HOLOTEXT_DATA_DIR");

    qputenv("HOLOTEXT_DATA_DIR", dataDir.toUtf8());
    const QString found = holotext::core::resourceDir();
    qputenv("HOLOTEXT_DATA_DIR", previous.toUtf8());

    QCOMPARE(found, QDir::cleanPath(dataDir));
    QVERIFY(QFileInfo::exists(found + "/web/index.html"));
}

void TestCore::nativeShortcut_spelledForThePlatform()
{
#ifdef Q_OS_MACOS
    const QString ctrlB = nativeShortcut(QStringLiteral("Ctrl+B"));
    QVERIFY(ctrlB.contains(QString::fromUtf8("⌘")));
    QVERIFY(ctrlB.contains(QLatin1Char('B')));
#else
    QCOMPARE(nativeShortcut(QStringLiteral("Ctrl+B")), QStringLiteral("Ctrl+B"));
#endif
    QVERIFY(!nativeShortcut(QStringLiteral("Alt+Left")).isEmpty());
    QCOMPARE(nativeShortcut(QString()), QString());
}

QTEST_GUILESS_MAIN(TestCore)
#include "tst_core.moc"
