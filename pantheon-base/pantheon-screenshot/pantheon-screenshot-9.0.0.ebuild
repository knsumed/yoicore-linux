# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Screenshot tool of the Pantheon desktop"

LICENSE="LGPL-3+"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libportal:=[vala]
	gui-libs/gtk:4
	x11-libs/gdk-pixbuf:2
"
RDEPEND="${DEPEND}"
