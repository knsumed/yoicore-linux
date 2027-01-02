# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit chromium-2 desktop xdg

DESCRIPTION="Music player for the servers Navidrome, Jellyfin and OpenSubsonic"
HOMEPAGE="https://github.com/jeffvli/feishin"
SRC_URI="https://github.com/jeffvli/feishin/releases/download/v${PV}/Feishin-linux-x64.tar.xz -> ${P}.tar.xz"
S="${WORKDIR}/Feishin-linux-x64"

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
	media-video/mpv
"

QA_PREBUILT="*"

pkg_setup() {
	chromium_suid_sandbox_check_kernel_config
}

src_install() {
	dodir /opt
	cp -a "${S}" "${ED}"/opt/feishin || die
	fperms 4755 /opt/feishin/chrome-sandbox
	dosym -r /opt/feishin/feishin /usr/bin/feishin

	local size
	for size in 16 32 48 64 128 256 512; do
		newicon -s ${size} resources/assets/icons/${size}x${size}.png feishin.png
	done
	make_desktop_entry --eapi9 feishin -n Feishin -i feishin \
		-c "AudioVideo;Audio;Player;" -C "Play the music of your own server"
}
