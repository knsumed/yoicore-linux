# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.26.0
QTMIN=6.11.2
inherit ecm plasma.kde.org xdg

DESCRIPTION="Plasma shell, lock screen and settings for phones and tablets"
HOMEPAGE="https://plasma-mobile.org/"

LICENSE="Apache-2.0 BSD-2 CC0-1.0 CC-BY-SA-4.0 GPL-2 GPL-2+ GPL-3 GPL-3+ LGPL-2+ LGPL-2.1 LGPL-2.1+ LGPL-3 MIT"
SLOT="6"
KEYWORDS="amd64"

COMMON_DEPEND="
	dev-libs/kirigami-addons:6
	dev-libs/qcoro[dbus,qml]
	dev-libs/wayland
	>=dev-qt/qtbase-${QTMIN}:6=[dbus,gui,wayland,widgets,xml]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=dev-qt/qtsensors-${QTMIN}:6
	>=kde-frameworks/kauth-${KFMIN}:6
	>=kde-frameworks/kcmutils-${KFMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/kdbusaddons-${KFMIN}:6
	>=kde-frameworks/kglobalaccel-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kio-${KFMIN}:6
	>=kde-frameworks/kitemmodels-${KFMIN}:6
	>=kde-frameworks/kjobwidgets-${KFMIN}:6
	>=kde-frameworks/knotifications-${KFMIN}:6
	>=kde-frameworks/kpackage-${KFMIN}:6
	>=kde-frameworks/kservice-${KFMIN}:6
	>=kde-frameworks/kwindowsystem-${KFMIN}:6
	>=kde-frameworks/modemmanager-qt-${KFMIN}:6
	>=kde-frameworks/networkmanager-qt-${KFMIN}:6
	>=kde-frameworks/solid-${KFMIN}:6
	>=kde-plasma/kpipewire-${KDE_CATV}:6
	>=kde-plasma/kwayland-${KDE_CATV}:6
	>=kde-plasma/kwin-${KDE_CATV}:6=
	>=kde-plasma/layer-shell-qt-${KDE_CATV}:6
	>=kde-plasma/libkscreen-${KDE_CATV}:6=
	>=kde-plasma/libplasma-${KDE_CATV}:6=
	>=kde-plasma/plasma-activities-${KDE_CATV}:6=
	>=kde-plasma/plasma-workspace-${KDE_CATV}:6
	media-libs/libepoxy
	virtual/libudev:=
	x11-libs/libxcb:=
"
RDEPEND="${COMMON_DEPEND}
	>=dev-qt/qt5compat-${QTMIN}:6[qml]
	>=kde-frameworks/bluez-qt-${KFMIN}:6
	>=kde-frameworks/kdeclarative-${KFMIN}:6
	>=kde-frameworks/kirigami-${KFMIN}:6
	>=kde-frameworks/knewstuff-${KFMIN}:6
	>=kde-frameworks/ksvg-${KFMIN}:6
	>=kde-plasma/bluedevil-${KDE_CATV}:6
	>=kde-plasma/kde-cli-tools-${KDE_CATV}:6
	>=kde-plasma/kscreen-${KDE_CATV}:6
	>=kde-plasma/milou-${KDE_CATV}:6
	>=kde-plasma/plasma-nano-${KDE_CATV}:6
	>=kde-plasma/plasma-nm-${KDE_CATV}:6
	>=kde-plasma/plasma-pa-${KDE_CATV}:6
	>=kde-plasma/powerdevil-${KDE_CATV}:6
"
DEPEND="${COMMON_DEPEND}
	dev-libs/plasma-wayland-protocols
	dev-util/vulkan-headers
"
BDEPEND="
	>=dev-qt/qtbase-${QTMIN}:6[wayland]
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_prepare() {
	ecm_src_prepare
	# ecm_add_qml_module() is used without its module
	sed -i '0,/^include(ECMFindQmlModule)/s//&\ninclude(ECMQmlModule)/' CMakeLists.txt || die
}
