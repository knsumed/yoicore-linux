# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Qt theme provider for Hyprland"
HOMEPAGE="https://github.com/hyprwm/hyprqt6engine"
SRC_URI="https://github.com/hyprwm/hyprqt6engine/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/hyprlang:=
	dev-qt/qtbase:6
	gui-libs/hyprutils:=
	kde-frameworks/kcolorscheme:6
	kde-frameworks/kconfig:6
	kde-frameworks/kiconthemes:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	# Qt 6.10 and later have the private modules in packages of their own
	sed -i -e '/^find_package(Qt6/s/ Widgets)/ GuiPrivate Widgets WidgetsPrivate)/' CMakeLists.txt || die
	cmake_src_prepare
}
