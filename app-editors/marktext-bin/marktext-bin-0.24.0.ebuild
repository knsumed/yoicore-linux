# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit chromium-2 desktop unpacker xdg

DESCRIPTION="Markdown editor that shows the finished text while you write"
HOMEPAGE="https://github.com/marktext/marktext"
SRC_URI="https://github.com/marktext/marktext/releases/download/v${PV}/marktext-linux-${PV}.deb"
S="${WORKDIR}"

LICENSE="MIT BSD"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	app-crypt/libsecret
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
	x11-libs/libxkbfile
"

QA_PREBUILT="*"

pkg_setup() {
	chromium_suid_sandbox_check_kernel_config
}

src_install() {
	dodir /opt
	cp -a opt/MarkText "${ED}"/opt/ || die
	fperms 4755 /opt/MarkText/chrome-sandbox
	dosym -r /opt/MarkText/marktext /usr/bin/marktext

	domenu usr/share/applications/marktext.desktop
	insinto /usr/share
	doins -r usr/share/{icons,mime}
}
