# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

DESCRIPTION="Send files to nearby devices over the local network, without a server"
HOMEPAGE="https://localsend.org/"
SRC_URI="https://github.com/localsend/localsend/releases/download/v${PV}/LocalSend-${PV}-linux-x86-64.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/glib:2
	dev-libs/libayatana-appindicator
	media-libs/fontconfig
	media-libs/harfbuzz
	media-libs/libepoxy
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/pango
	x11-misc/xdg-user-dirs
"

QA_PREBUILT="*"

src_prepare() {
	default

	# For Java programs only, needs libjvm.so
	rm -f lib/libdartjni.so || die
}

src_install() {
	insinto /opt/localsend
	doins -r data lib
	exeinto /opt/localsend
	doexe localsend_app
	dosym -r /opt/localsend/localsend_app /usr/bin/localsend_app
	dosym localsend_app /usr/bin/localsend

	newicon -s 256 data/flutter_assets/assets/img/logo-256.png localsend.png
	# The name is the program's own, so its window gets the icon.
	newmenu - org.localsend.localsend_app.desktop <<-EOF
		[Desktop Entry]
		Type=Application
		Name=LocalSend
		Comment=Send files to nearby devices
		Exec=localsend_app %U
		Icon=localsend
		Categories=Network;FileTransfer;
	EOF
}
