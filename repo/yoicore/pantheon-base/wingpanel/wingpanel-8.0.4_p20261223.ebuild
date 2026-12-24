# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="c13729dac9bccfefcca4738b5e3a54da58a3506b"

inherit pantheon

DESCRIPTION="Top panel of the Pantheon desktop"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	dev-libs/wayland
	gui-libs/gtk:4[wayland]
	pantheon-base/gala:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/wayland-scanner
"
