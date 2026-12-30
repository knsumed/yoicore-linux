# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit chromium-2 desktop unpacker xdg

DESCRIPTION="Markdown editor for notes, papers and books, with citations"
HOMEPAGE="https://www.zettlr.com/"
SRC_URI="https://github.com/Zettlr/Zettlr/releases/download/v${PV}/Zettlr-${PV}-amd64.deb"
S="${WORKDIR}"

LICENSE="GPL-3 MIT BSD"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/mesa
	net-print/cups
	sys-apps/dbus
	virtual/libudev
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-misc/xdg-utils
"

QA_PREBUILT="*"

pkg_setup() {
	chromium_suid_sandbox_check_kernel_config
}

src_install() {
	dodir /opt
	cp -a usr/lib/zettlr "${ED}"/opt/zettlr || die
	fperms 4755 /opt/zettlr/chrome-sandbox
	dosym -r /opt/zettlr/Zettlr /usr/bin/zettlr

	domenu usr/share/applications/zettlr.desktop
	doicon usr/share/pixmaps/zettlr.png
}
