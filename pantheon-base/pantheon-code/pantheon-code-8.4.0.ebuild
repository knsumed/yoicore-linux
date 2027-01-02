# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Code editor of the Pantheon desktop"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	app-text/editorconfig-core-c
	app-text/gtkspell:3[vala]
	dev-lang/vala:0.56
	dev-libs/glib:2
	dev-libs/granite6
	dev-libs/libgee:0.8=
	dev-libs/libgit2-glib[vala]
	dev-libs/libpeas:2
	gui-libs/libhandy:1[vala]
	media-libs/fontconfig
	net-libs/libsoup:3.0[vala]
	x11-libs/gtk+:3
	x11-libs/gtksourceview:4[vala]
	x11-libs/pango
	x11-libs/vte:2.91[vala]
"
RDEPEND="
	${DEPEND}
	dev-util/ctags
"
