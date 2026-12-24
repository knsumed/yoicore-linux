# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Message bus and autostart programs for sessions without systemd"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

# sys-apps/dbus[X] installs a script of its own for this.
RDEPEND="
	sys-apps/dbus[-X]
	x11-misc/dex
"

src_install() {
	exeinto /etc/X11/xinit/xinitrc.d
	doexe "${FILESDIR}"/80-xsession-dbus
	exeinto /usr/libexec
	doexe "${FILESDIR}"/session-autostart
}
