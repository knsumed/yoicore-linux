# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Blue light filter for Hyprland"
HOMEPAGE="https://github.com/hyprwm/hyprsunset"
SRC_URI="https://github.com/hyprwm/hyprsunset/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=dev-libs/hyprlang-0.6.8:=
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

src_install() {
	cmake_src_install
	# yoiCore: OpenRC, no systemd user units.
	rm -rf "${ED}"/usr/lib/systemd || die
}
