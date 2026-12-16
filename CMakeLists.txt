cmake_minimum_required(VERSION 3.21)

# The release version lives here only; CI checks that the git tag matches it.
project(holotext VERSION 0.1.0 LANGUAGES CXX)

set(HOLOTEXT_APP_ID "io.github.esteban_plaza.holotext" CACHE STRING "Reverse-DNS application id")

if(APPLE)
    enable_language(OBJCXX)
endif()

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 WebEngineQuick WebChannel Svg)
qt_standard_project_setup(REQUIRES 6.8)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(HOLOTEXT_BUILD_TESTS "Build unit tests" ON)

# ── Logic shared by the app and the tests (QtCore only) ──
add_library(holotext_core STATIC src/core.cpp src/core.h)
target_link_libraries(holotext_core PUBLIC Qt6::Core)
target_include_directories(holotext_core PUBLIC src)
# Lets a build tree run without installing: data/ is found next to the sources.
target_compile_definitions(holotext_core PRIVATE HOLOTEXT_SOURCE_DATA_DIR="${CMAKE_SOURCE_DIR}/data")

qt_add_executable(holotext MACOSX_BUNDLE
    src/main.cpp
    src/fileopenfilter.h
)
target_compile_definitions(holotext PRIVATE
    HOLOTEXT_VERSION="${PROJECT_VERSION}"
    HOLOTEXT_APP_ID="${HOLOTEXT_APP_ID}"
)

set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(holotext
    URI Holotext
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/Theme.qml
        qml/Icon.qml
        qml/IconButton.qml
        qml/TopBar.qml
        qml/Sidebar.qml
        qml/FindBar.qml
    SOURCES
        src/coreobject.h src/coreobject.cpp
        src/document.h src/document.cpp
        src/bridge.h src/bridge.cpp
)

target_link_libraries(holotext PRIVATE
    holotext_core
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2
    Qt6::WebEngineQuick Qt6::WebChannel Qt6::Svg
)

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
        OUTPUT_NAME holotext
        MACOSX_BUNDLE_INFO_PLIST "${CMAKE_SOURCE_DIR}/packaging/macos/Info.plist.in"
        MACOSX_BUNDLE_GUI_IDENTIFIER "${HOLOTEXT_APP_ID}"
        MACOSX_BUNDLE_BUNDLE_NAME "holotext"
        MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}"
        MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION}"
    )
    # data/ goes into Contents/Resources so the bundle is self-contained.
    add_custom_command(TARGET holotext POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_directory "${CMAKE_SOURCE_DIR}/data" "$<TARGET_BUNDLE_CONTENT_DIR:holotext>/Resources"
        VERBATIM)
endif()

include(GNUInstallDirs)
install(TARGETS holotext
    BUNDLE DESTINATION .
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})

if(NOT APPLE)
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
    target_link_libraries(tst_core PRIVATE holotext_core Qt6::Test)
    target_compile_definitions(tst_core PRIVATE HOLOTEXT_TEST_DATA_DIR="${CMAKE_SOURCE_DIR}/data")
    add_test(NAME tst_core COMMAND tst_core)
endif()
