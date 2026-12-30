# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit unpacker xdg

DESCRIPTION="Remote desktop: see and control another computer"
HOMEPAGE="https://rustdesk.com/"
SRC_URI="https://github.com/rustdesk/rustdesk/releases/download/${PV}/rustdesk-${PV}-x86_64.deb -> ${P}.deb"
S="${WORKDIR}"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/glib:2
	dev-libs/libayatana-appindicator
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/gst-plugins-base:1.0
	media-libs/gstreamer:1.0
	media-libs/libepoxy
	media-libs/libpulse
	media-libs/libva
	media-video/pipewire[gstreamer(-)]
	net-misc/curl
	sys-apps/dbus
	sys-auth/polkit
	sys-libs/pam
	sys-process/procps
	virtual/zlib
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/libdrm
	x11-libs/libX11
	x11-libs/libXfixes
	x11-libs/libXtst
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-misc/xdotool
"

QA_PREBUILT="*"

src_install() {
	insinto /usr/share
	doins -r usr/share/{applications,icons}

	# The program looks for its files at this path
	insinto /usr/share/rustdesk
	doins -r usr/share/rustdesk/{data,files,lib}
	rm -r "${ED}"/usr/share/rustdesk/files/systemd || die
	fperms +x /usr/share/rustdesk/files/polkit
	exeinto /usr/share/rustdesk
	doexe usr/share/rustdesk/rustdesk
	dosym -r /usr/share/rustdesk/rustdesk /usr/bin/rustdesk

	# Capture of the screen without X, loaded from this path
	exeinto /usr/lib/rustdesk
	doexe usr/lib/rustdesk/libdrmtap.so.0.*
	dosym "$(basename usr/lib/rustdesk/libdrmtap.so.0.*)" /usr/lib/rustdesk/libdrmtap.so.0

	newinitd "${FILESDIR}"/rustdesk.initd rustdesk
}

pkg_postinst() {
	xdg_pkg_postinst

	elog "To let others control this computer also when nobody is logged in,"
	elog "start the service:"
	elog "  rc-update add rustdesk default && rc-service rustdesk start"
}
