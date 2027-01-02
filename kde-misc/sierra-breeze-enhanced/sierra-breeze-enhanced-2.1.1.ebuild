# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Window decoration for KWin in the style of macOS"
HOMEPAGE="https://github.com/kupiqu/SierraBreezeEnhanced"
SRC_URI="https://github.com/kupiqu/SierraBreezeEnhanced/archive/refs/tags/V.${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/SierraBreezeEnhanced-V.${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qt5compat:6
	dev-qt/qtbase:6=[dbus,gui,widgets,X]
	kde-frameworks/kcmutils:6
	kde-frameworks/kconfig:6
	kde-frameworks/kconfigwidgets:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kguiaddons:6
	kde-frameworks/ki18n:6
	kde-frameworks/kiconthemes:6
	kde-frameworks/kwidgetsaddons:6
	kde-frameworks/kwindowsystem:6
	kde-plasma/kdecoration:6
	x11-libs/libxcb:=
"
RDEPEND="${DEPEND}"

src_prepare() {
	# Qt 6.10 and later: private modules are looked up by name
	sed -i "s/^             COMPONENTS Widgets DBus)/             COMPONENTS Widgets DBus GuiPrivate)/" CMakeLists.txt || die
	ecm_src_prepare
}
