# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Autostart programs and volume keys for X11 window managers without them"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

# xinit's 80-dbus-session gives the session bus.
RDEPEND="
	app-misc/brightnessctl
	media-sound/playerctl
	media-video/wireplumber
	sys-apps/dbus
	x11-apps/xinit
	x11-misc/dex
	x11-misc/sxhkd
"

src_install() {
	exeinto /etc/X11/xinit/xinitrc.d
	doexe "${FILESDIR}"/70-session-autostart
	exeinto /usr/libexec
	doexe "${FILESDIR}"/{session-autostart,yoicore-keys}
	insinto /usr/share/yoicore
	doins "${FILESDIR}"/keys.sxhkdrc
	insinto /etc/xdg/autostart
	doins "${FILESDIR}"/yoicore-keys.desktop
}
