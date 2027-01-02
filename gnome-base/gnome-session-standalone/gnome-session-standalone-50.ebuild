# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Starts the Phosh and GNOME Flashback sessions without systemd"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gnome-base/gnome-session-50
	gnome-base/gnome-settings-daemon
	dev-libs/glib:2
	sys-apps/dbus
"

src_install() {
	exeinto /usr/libexec
	doexe "${FILESDIR}"/gnome-session-standalone
}
