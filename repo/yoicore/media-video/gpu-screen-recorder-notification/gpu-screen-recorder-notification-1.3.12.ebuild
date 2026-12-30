# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Notifications in the style of ShadowPlay for GPU Screen Recorder"
HOMEPAGE="https://git.dec05eba.com/gpu-screen-recorder-notification/about/"
SRC_URI="https://dec05eba.com/snapshot/${PN}.git.${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}"

LICENSE="GPL-3 CC-BY-4.0 LGPL-3 MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/wayland
	gui-libs/libdecor
	media-libs/libglvnd[X]
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXrandr
	x11-libs/libXrender
	x11-libs/libxkbcommon
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_install() {
	meson_src_install
	rm -r "${ED}"/usr/share/licenses || die
}
