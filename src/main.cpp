#include "a11ycheck.h"
#include "core.h"
#include "coreobject.h"
#include "fileopenfilter.h"
#include "navbuttonfilter.h"

#include <QCommandLineParser>
#include <QFileInfo>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QScreen>
#include <QTimer>
#include <QTextStream>
#include <QVariantMap>
#include <QtWebEngineQuick/qtwebenginequickglobal.h>

#ifdef Q_OS_MACOS
#include "macglass.h"
#endif
#ifdef Q_OS_WIN
#include "winmica.h"
#endif

namespace core = holotext::core;

int main(int argc, char* argv[])
{
    if (qEnvironmentVariableIsEmpty("QTWEBENGINE_CHROMIUM_FLAGS"))
        // Keep the renderer drawing while the window is hidden or covered: otherwise some compositors
        // show a black page when it comes back.
        qputenv("QTWEBENGINE_CHROMIUM_FLAGS",
                "--log-level=3 --disable-renderer-backgrounding --disable-backgrounding-occluded-windows "
                // Lets the page free replaced documents after live reloads (see scheduleCollect in app.js).
                "--js-flags=--expose-gc");

    QCoreApplication::setAttribute(Qt::AA_ShareOpenGLContexts);
    QtWebEngineQuick::initialize();

    QGuiApplication app(argc, argv);
    app.setApplicationName("holotext");
    app.setApplicationDisplayName("Holotext");
    app.setOrganizationName("holotext");
    app.setApplicationVersion(HOLOTEXT_VERSION);
    app.setDesktopFileName(HOLOTEXT_APP_ID);
    app.setWindowIcon(QIcon(core::resourceDir() + "/icons/holotext.svg"));

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Holotext — a Markdown and PDF viewer with Mermaid diagrams."));
    parser.addHelpOption();
    parser.addVersionOption();
    parser.addPositionalArgument(QStringLiteral("file"), QStringLiteral("Markdown file to open"), QStringLiteral("[file]"));
    QCommandLineOption themeOption(QStringLiteral("theme"), QStringLiteral("Start with this theme."),
                                   QStringLiteral("dark|light"));
    parser.addOption(themeOption);
    parser.process(app);

    const QString theme = parser.value(themeOption);
    if (!theme.isEmpty() && theme != QLatin1String("dark") && theme != QLatin1String("light")) {
        QTextStream err(stderr);
        err << "holotext: invalid theme '" << theme << "' (use dark or light)\n";
        return 2;
    }
    const QStringList positional = parser.positionalArguments();
    const QString file = positional.isEmpty() ? QString() : QFileInfo(positional.first()).absoluteFilePath();

    // Our own components draw themselves (Basic); the Fluent chrome builds on FluentWinUI3.
    QQuickStyle::setStyle(CoreObject::fluent() ? "FluentWinUI3" : "Basic");

    int interId = -1;
    const QStringList fontFiles = {"InterVariable.woff2", "InterVariable-Italic.woff2",
                                   "JetBrainsMono.woff2", "JetBrainsMono-Italic.woff2"};
    for (const QString& f : fontFiles) {
        const int id = QFontDatabase::addApplicationFont(core::resourceDir() + "/web/fonts/" + f);
        if (f == QLatin1String("InterVariable.woff2"))
            interId = id;
    }
    const QStringList interFamilies = interId >= 0 ? QFontDatabase::applicationFontFamilies(interId) : QStringList();
    QString uiFamily;
    if (!interFamilies.isEmpty()) {
        uiFamily = interFamilies.first();
    } else {
        const QStringList installed = QFontDatabase::families();
        for (const char* candidate : {"Inter", "SF Pro Text", "IBM Plex Sans", "Cantarell", "Noto Sans"}) {
            if (installed.contains(QString::fromLatin1(candidate))) {
                uiFamily = QString::fromLatin1(candidate);
                break;
            }
        }
        if (uiFamily.isEmpty())
            uiFamily = app.font().family();
    }
    if (CoreObject::fluent()) {
        // Windows 11 type ramp: Segoe UI Variable, Segoe UI on Windows 10.
        const QStringList installed = QFontDatabase::families();
        for (const char* candidate : {"Segoe UI Variable Text", "Segoe UI"}) {
            if (installed.contains(QString::fromLatin1(candidate))) {
                uiFamily = QString::fromLatin1(candidate);
                break;
            }
        }
    }
    QFont font(uiFamily);
#ifdef Q_OS_MACOS
    font.setPointSizeF(13);
#else
    font.setPointSizeF(10);
#endif
    font.setHintingPreference(QFont::PreferNoHinting);
    app.setFont(font);

    FileOpenFilter filter;
    app.installEventFilter(&filter);

#ifdef Q_OS_MACOS
    holotext::prepareMacGlass();
#endif
#ifdef Q_OS_WIN
    holotext::prepareWinMica();
#endif
    QQmlApplicationEngine engine;
    QVariantMap initialProps;
    initialProps.insert("startFile", file);
    initialProps.insert("startTheme", theme);
    // Windows gets the Fluent chrome from qml/+fluent/.
    if (CoreObject::fluent())
        engine.setExtraFileSelectors({QStringLiteral("fluent")});
    engine.setInitialProperties(initialProps);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] {
        QCoreApplication::exit(1);
    }, Qt::QueuedConnection);
    engine.loadFromModule("Holotext", "Main");

    if (engine.rootObjects().isEmpty())
        return 1;
    QObject* root = engine.rootObjects().first();

    QObject::connect(&filter, &FileOpenFilter::fileOpened, root, [root](const QString& p) {
        QMetaObject::invokeMethod(root, "openPath", Q_ARG(QVariant, QVariant(p)));
    });
    filter.setReady();

    NavButtonFilter navButtons;
    app.installEventFilter(&navButtons);
    QObject::connect(&navButtons, &NavButtonFilter::navigate, root, [root](int direction) {
        QMetaObject::invokeMethod(root, direction < 0 ? "goBack" : "goForward");
    });

#ifdef Q_OS_MACOS
    if (auto* w = qobject_cast<QQuickWindow*>(root))
        holotext::applyMacGlass(w);
#endif
#ifdef Q_OS_WIN
    if (auto* w = qobject_cast<QQuickWindow*>(root))
        holotext::applyWinMica(w);
#endif

    // Smoke tests and docs: HOLOTEXT_SCREENSHOT=out.png saves the window after a few seconds and quits.
    const QString shot = qEnvironmentVariable("HOLOTEXT_SCREENSHOT");
    if (!shot.isEmpty()) {
        if (auto* w = qobject_cast<QQuickWindow*>(root)) {
            QTimer::singleShot(qEnvironmentVariableIntValue("HOLOTEXT_SCREENSHOT_DELAY") > 0
                                   ? qEnvironmentVariableIntValue("HOLOTEXT_SCREENSHOT_DELAY") : 5000,
                               w, [w, shot] {
                                   bool ok = w->grabWindow().save(shot);
                                   // HOLOTEXT_SCREENSHOT_DESKTOP=out.png also saves the window as composited on
                                   // screen: frame, title bar and the system backdrop (Mica) included.
                                   const QString desk = qEnvironmentVariable("HOLOTEXT_SCREENSHOT_DESKTOP");
                                   if (!desk.isEmpty() && w->screen()) {
                                       const QRect fg = w->frameGeometry();
                                       const QRect sg = w->screen()->geometry();
                                       ok = w->screen()->grabWindow(0, fg.x() - sg.x(), fg.y() - sg.y(), fg.width(), fg.height())
                                                .save(desk) && ok;
                                   }
                                   QCoreApplication::exit(ok ? 0 : 3);
                               });
        }
    }

    // Accessibility self-check (CI): HOLOTEXT_A11Y_CHECK=1 walks the window's accessibility tree once the UI has
    // loaded, prints the problems, and exits 0 when there are none, 1 otherwise.
    if (qEnvironmentVariable("HOLOTEXT_A11Y_CHECK") == QStringLiteral("1")) {
        if (auto* w = qobject_cast<QQuickWindow*>(root)) {
            const int readyMs = qEnvironmentVariableIntValue("HOLOTEXT_SCREENSHOT_DELAY") > 0
                                    ? qEnvironmentVariableIntValue("HOLOTEXT_SCREENSHOT_DELAY") : 5000;
            QTimer::singleShot(readyMs, w, [w] {
                // Open the sidebar so its controls are checked too. The user's saved preference is put back
                // before exiting, so the check leaves no trace in their settings.
                const QVariant original = w->property("sidebarOpen");
                w->setProperty("sidebarOpen", true);
                QTimer::singleShot(500, w, [w, original] {
                    QTextStream out(stdout);
                    const int problems = holotext::runA11yCheck(w, out);
                    w->setProperty("sidebarOpen", original);
                    QCoreApplication::exit(problems == 0 ? 0 : 1);
                });
            });
        }
    }

    return app.exec();
}
