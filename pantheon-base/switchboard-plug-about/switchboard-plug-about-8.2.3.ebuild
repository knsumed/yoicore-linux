# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-system"

inherit pantheon

DESCRIPTION="System information page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	dev-libs/appstream:=[vala]
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	dev-libs/json-glib
	dev-libs/libgudev:=
	dev-libs/packagekit-glib2
	gnome-base/libgtop:2=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	net-libs/libsoup:3.0[vala]
	pantheon-base/switchboard
	sys-apps/fwupd[introspection]
	sys-auth/polkit
	sys-fs/udisks:2
"
RDEPEND="
	${DEPEND}
	pantheon-base/pantheon-settings-daemon
"
