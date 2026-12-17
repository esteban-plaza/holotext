cmake_minimum_required(VERSION 3.21)

# The release version lives here only; CI checks that the git tag matches it.
project(holotext VERSION 0.4.0 LANGUAGES CXX)

set(HOLOTEXT_APP_ID "io.github.esteban_plaza.holotext" CACHE STRING "Reverse-DNS application id")

if(APPLE)
    enable_language(OBJCXX)
endif()

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 WebEngineQuick WebChannel Svg PdfQuick)
qt_standard_project_setup(REQUIRES 6.8)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(HOLOTEXT_BUILD_TESTS "Build unit tests" ON)

# ── Logic shared by the app and the tests (QtCore, plus QKeySequence from QtGui) ──
add_library(holotext_core STATIC src/core.cpp src/core.h)
target_link_libraries(holotext_core PUBLIC Qt6::Core Qt6::Gui)
target_include_directories(holotext_core PUBLIC src)
# Lets a build tree run without installing: data/ is found next to the sources.
target_compile_definitions(holotext_core PRIVATE HOLOTEXT_SOURCE_DATA_DIR="${CMAKE_SOURCE_DIR}/data")

qt_add_executable(holotext MACOSX_BUNDLE
    src/main.cpp
    src/fileopenfilter.h
    src/navbuttonfilter.h
    src/a11ycheck.h
    src/a11ycheck.cpp
)
target_compile_definitions(holotext PRIVATE
    HOLOTEXT_VERSION="${PROJECT_VERSION}"
    HOLOTEXT_APP_ID="${HOLOTEXT_APP_ID}"
)

option(HOLOTEXT_FLUENT_PREVIEW "Also build the Windows Fluent UI on other platforms (run with HOLOTEXT_FLUENT=1)" OFF)
set(HOLOTEXT_FLUENT_QML "")
if(WIN32 OR HOLOTEXT_FLUENT_PREVIEW)
    # File-selector variants: loaded instead of qml/X.qml when the "fluent" selector is active.
    set(HOLOTEXT_FLUENT_QML
        qml/+fluent/Icon.qml
        qml/+fluent/IconButton.qml
        qml/+fluent/TopBar.qml
        qml/+fluent/Sidebar.qml
        qml/+fluent/FindBar.qml)
endif()

set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(holotext
    URI Holotext
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/MacMenuBar.qml
        qml/Theme.qml
        qml/Icon.qml
        qml/IconButton.qml
        qml/TopBar.qml
        qml/Sidebar.qml
        qml/FindBar.qml
        qml/PdfPane.qml
        ${HOLOTEXT_FLUENT_QML}
    SOURCES
        src/coreobject.h src/coreobject.cpp
        src/document.h src/document.cpp
        src/history.h src/history.cpp
        src/bridge.h src/bridge.cpp
)

target_link_libraries(holotext PRIVATE
    holotext_core
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2
    Qt6::WebEngineQuick Qt6::WebChannel Qt6::Svg Qt6::PdfQuick
)

if(HOLOTEXT_FLUENT_PREVIEW AND NOT WIN32)
    target_compile_definitions(holotext PRIVATE HOLOTEXT_FLUENT_PREVIEW)
endif()

if(WIN32)
    # Executable icon and version info.
    set(HOLOTEXT_ICO "${CMAKE_SOURCE_DIR}/packaging/windows/holotext.ico")
    configure_file(packaging/windows/holotext.rc.in "${CMAKE_BINARY_DIR}/holotext.rc" @ONLY)
    target_sources(holotext PRIVATE src/winmica.h src/winmica.cpp "${CMAKE_BINARY_DIR}/holotext.rc")
    target_link_libraries(holotext PRIVATE dwmapi)
    set_target_properties(holotext PROPERTIES WIN32_EXECUTABLE TRUE)
endif()

if(APPLE)
    target_sources(holotext PRIVATE src/macglass.h src/macglass.mm)
    target_link_libraries(holotext PRIVATE "-framework AppKit")

    set(MACOSX_BUNDLE_ICON_FILE holotext.icns)
    set(icns "${CMAKE_SOURCE_DIR}/packaging/macos/holotext.icns")
    if(EXISTS "${icns}")
        target_sources(holotext PRIVATE "${icns}")
        set_source_files_properties("${icns}" PROPERTIES MACOSX_PACKAGE_LOCATION Resources)
    endif()
    set_target_properties(holotext PROPERTIES
        OUTPUT_NAME Holotext
        MACOSX_BUNDLE_INFO_PLIST "${CMAKE_SOURCE_DIR}/packaging/macos/Info.plist.in"
        MACOSX_BUNDLE_GUI_IDENTIFIER "${HOLOTEXT_APP_ID}"
        MACOSX_BUNDLE_BUNDLE_NAME "Holotext"
        MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}"
        MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION}"
    )
    # data/ goes into Contents/Resources so the bundle is self-contained.
    add_custom_command(TARGET holotext POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_directory "${CMAKE_SOURCE_DIR}/data" "$<TARGET_BUNDLE_CONTENT_DIR:holotext>/Resources"
        VERBATIM)
endif()

include(GNUInstallDirs)
if(WIN32)
    # Windows layout: holotext.exe with data\ next to it (windeployqt adds the Qt runtime).
    install(TARGETS holotext RUNTIME DESTINATION .)
    install(DIRECTORY data/ DESTINATION data)
else()
    install(TARGETS holotext
        BUNDLE DESTINATION .
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
endif()

if(NOT APPLE AND NOT WIN32)
    install(DIRECTORY data/web data/samples data/icons DESTINATION ${CMAKE_INSTALL_DATADIR}/holotext)
    install(FILES data/icons/holotext.svg
        DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps
        RENAME ${HOLOTEXT_APP_ID}.svg)
    install(FILES packaging/flatpak/${HOLOTEXT_APP_ID}.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
    install(FILES packaging/flatpak/${HOLOTEXT_APP_ID}.metainfo.xml DESTINATION ${CMAKE_INSTALL_DATADIR}/metainfo)
endif()

if(HOLOTEXT_BUILD_TESTS)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    enable_testing()
    qt_add_executable(tst_core tests/tst_core.cpp)
    target_link_libraries(tst_core PRIVATE holotext_core Qt6::Test Qt6::Gui)
    # qt_add_executable makes GUI-subsystem binaries on Windows; tests need a console for their output.
    set_target_properties(tst_core PROPERTIES WIN32_EXECUTABLE FALSE)
    target_compile_definitions(tst_core PRIVATE HOLOTEXT_TEST_DATA_DIR="${CMAKE_SOURCE_DIR}/data")
    add_test(NAME tst_core COMMAND tst_core)
endif()
