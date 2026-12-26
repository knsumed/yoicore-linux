# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-security-privacy"

inherit pantheon

DESCRIPTION="Security and privacy page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	pantheon-base/switchboard
	sys-auth/polkit
"
RDEPEND="
	${DEPEND}
	pantheon-base/gala
	pantheon-base/pantheon-settings-daemon
"

PATCHES=( "${FILESDIR}"/switchboard-plug-security-privacy-no-zeitgeist.patch )
