# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="X11 session for window managers that start no panel, sound or network programs"
HOMEPAGE="https://github.com/knsumed/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	sys-apps/dbus
	x11-misc/dex
"

src_install() {
	dobin "${FILESDIR}"/wm-session
}
