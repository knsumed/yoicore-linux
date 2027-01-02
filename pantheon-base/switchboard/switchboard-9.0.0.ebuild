# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings"

inherit pantheon

DESCRIPTION="System settings of the Pantheon desktop"

LICENSE="LGPL-2.1"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-lang/sassc
"
