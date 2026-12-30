# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit chromium-2 desktop unpacker xdg

DESCRIPTION="Web browser that blocks advertisements and trackers"
HOMEPAGE="https://brave.com/"
SRC_URI="https://github.com/brave/brave-browser/releases/download/v${PV}/brave-browser_${PV}_amd64.deb"
S="${WORKDIR}"

LICENSE="MPL-2.0 BSD"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="bindist mirror strip"

RDEPEND="
	app-misc/ca-certificates
	media-fonts/liberation-fonts
	media-libs/vulkan-loader
	net-misc/curl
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

src_prepare() {
	default

	# The daily job adds the package repository of Brave for other systems
	rm -r etc opt/brave.com/brave/{cron,apparmor.d,libqt5_shim.so,libqt6_shim.so} || die
	gunzip usr/share/man/man1/brave-browser-stable.1.gz || die
}

src_install() {
	dodir /opt
	cp -a opt/brave.com "${ED}"/opt || die
	fperms 4755 /opt/brave.com/brave/chrome-sandbox

	dosym -r /opt/brave.com/brave/brave-browser /usr/bin/brave-browser-stable
	dosym brave-browser-stable /usr/bin/brave

	domenu usr/share/applications/*.desktop
	insinto /usr/share/metainfo
	doins usr/share/appdata/brave-browser.appdata.xml
	newman usr/share/man/man1/brave-browser-stable.1 brave.1

	local size
	for size in 16 24 32 48 64 128 256; do
		newicon -s ${size} opt/brave.com/brave/product_logo_${size}.png brave-browser.png
	done
}
