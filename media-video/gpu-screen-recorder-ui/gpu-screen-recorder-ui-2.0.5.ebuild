# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit fcaps meson xdg

DESCRIPTION="Overlay in the style of ShadowPlay for GPU Screen Recorder"
HOMEPAGE="https://git.dec05eba.com/gpu-screen-recorder-ui/about/"
SRC_URI="https://dec05eba.com/snapshot/${PN}.git.${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}"

LICENSE="GPL-3 BSD-2 CC0-1.0 CC-BY-4.0 LGPL-3 MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/wayland
	gui-libs/libdecor
	media-libs/libglvnd[X]
	media-libs/libpulse
	media-libs/libva:=
	media-video/ffmpeg:=
	sys-apps/dbus
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXcursor
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libXrandr
	x11-libs/libXrender
	x11-libs/libdrm
	x11-libs/libxkbcommon
	x11-libs/pango
"
RDEPEND="
	${DEPEND}
	media-video/gpu-screen-recorder
	media-video/gpu-screen-recorder-notification
"
BDEPEND="
	dev-util/wayland-scanner
	virtual/pkgconfig
"

# Reads the keyboard for the global shortcuts
FILECAPS=( cap_setuid usr/bin/gsr-global-hotkeys )

src_configure() {
	local emesonargs=(
		-Dcapabilities=false
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	rm -r "${ED}"/usr/share/licenses || die
}

pkg_postinst() {
	fcaps_pkg_postinst
	xdg_pkg_postinst
}
