# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="File manager of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	app-text/poppler:=[cairo]
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/granite6
	dev-libs/libgee:0.8=
	dev-libs/libgit2-glib[vala]
	dev-libs/libportal:=[gtk,vala]
	gui-libs/libhandy:1[vala]
	media-libs/libcanberra
	net-libs/libcloudproviders[vala]
	x11-libs/gtk+:3[X,wayland]
	x11-libs/pango
"
RDEPEND="
	${DEPEND}
	gnome-base/gvfs
	xfce-base/tumbler
"

src_configure() {
	local emesonargs=(
		-Dwith-zeitgeist=disabled
		-Dsystemduserunitdir=no
	)
	meson_src_configure
}
