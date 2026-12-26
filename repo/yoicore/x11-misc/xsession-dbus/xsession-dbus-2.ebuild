# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Autostart programs for X11 window managers that start none"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

# xinit's 80-dbus-session gives the session bus.
RDEPEND="
	sys-apps/dbus
	x11-apps/xinit
	x11-misc/dex
"

src_install() {
	exeinto /etc/X11/xinit/xinitrc.d
	doexe "${FILESDIR}"/70-session-autostart
	exeinto /usr/libexec
	doexe "${FILESDIR}"/session-autostart
}
