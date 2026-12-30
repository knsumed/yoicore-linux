# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop ffmpeg-compat xdg

DESCRIPTION="Firefox-based browser with workspaces, split view and web panels"
HOMEPAGE="https://floorp.app/"
SRC_URI="https://github.com/Floorp-Projects/Floorp/releases/download/v${PV}/floorp-linux-x86_64.tar.xz -> ${P}.tar.xz"
S="${WORKDIR}/floorp"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="mirror strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/glib:2
	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/freetype
	media-libs/mesa
	media-video/ffmpeg-compat:7
	sys-apps/dbus
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[X]
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libXcomposite
	x11-libs/libXcursor
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libXrandr
	x11-libs/libXrender
	x11-libs/pango
"

QA_PREBUILT="*"

src_configure() {
	ffmpeg_compat_setup 7
}

src_install() {
	dodir /opt
	cp -a "${S}" "${ED}"/opt/floorp || die
	dosym -r /opt/floorp/floorp /usr/bin/floorp

	insinto /opt/floorp/distribution
	newins - policies.json <<-EOF
		{ "policies": { "DisableAppUpdate": true } }
	EOF

	local size
	for size in 16 32 48 64 128; do
		newicon -s ${size} browser/chrome/icons/default/default${size}.png floorp.png
	done
	domenu "${FILESDIR}"/floorp.desktop
}
