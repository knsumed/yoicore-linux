# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Polkit authentication agent of the Hypr ecosystem"
HOMEPAGE="https://github.com/hyprwm/hyprpolkitagent"
SRC_URI="https://github.com/hyprwm/hyprpolkitagent/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=gui-libs/hyprtoolkit-0.8.0:=
	x11-libs/libdrm
	x11-libs/pixman
	>=dev-libs/hyprlang-0.6.8:=
	>=dev-libs/hyprgraphics-0.9.0:=
	dev-cpp/sdbus-c++:=
	sys-auth/polkit
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	virtual/pkgconfig
"

src_install() {
	cmake_src_install
	# yoiCore: OpenRC, no systemd user units.
	rm -rf "${ED}"/usr/lib/systemd || die
}
