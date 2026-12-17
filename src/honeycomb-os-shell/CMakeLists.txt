cmake_minimum_required(VERSION 3.22)
project(honeycomb-shell VERSION 3.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets Quick Qml DBus)
find_package(LayerShellQt REQUIRED)
find_package(KF6WindowSystem REQUIRED)

add_executable(honeycomb-shell
    src/main.cpp
    src/AppModel.cpp
    src/WindowModel.cpp
    src/NotificationDaemon.cpp
    src/SystemBackend.cpp
    src/ShellController.cpp
    resources.qrc
)

target_link_libraries(honeycomb-shell PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Quick Qt6::Qml Qt6::DBus
    LayerShellQt::Interface
    KF6::WindowSystem
)

install(TARGETS honeycomb-shell RUNTIME DESTINATION /usr/local/bin)
