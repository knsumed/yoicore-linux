# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Idle daemon for Hyprland"
HOMEPAGE="https://github.com/hyprwm/hypridle"
SRC_URI="https://github.com/hyprwm/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=dev-libs/hyprlang-0.6.8:=
	dev-cpp/sdbus-c++:=
	dev-libs/wayland
"
DEPEND="
	${RDEPEND}
	>=dev-libs/hyprland-protocols-0.8.0
	dev-libs/wayland-protocols
"
BDEPEND="
	>=dev-util/hyprwayland-scanner-0.4.6
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_prepare() {
	# yoiCore: OpenRC, no systemd user units.
	sed -i -e '/systemd/d' CMakeLists.txt || die
	cmake_src_prepare
}

src_install() {
	cmake_src_install

	# yoiCore: hypridle stops without a configuration; its example suspends with
	# systemctl
	insinto /etc/xdg/hypr
	doins "${FILESDIR}"/hypridle.conf
}
