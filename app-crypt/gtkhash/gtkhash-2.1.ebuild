# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

DESCRIPTION="Compute checksums and message digests in a GTK window"
HOMEPAGE="https://github.com/tristanheaven/gtkhash"
SRC_URI="
	https://github.com/tristanheaven/gtkhash/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/libgcrypt:=
	sys-libs/zlib:=
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/glib-utils
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Dappstream=false
		-Dblake2=false
		-Dblake3=false
		-Dgcrypt=true
		-Dlibcrypto=false
		-Dmbedtls=false
		-Dnettle=false
		-Dsodium=false
		-Dxxhash=false
		-Dzlib=true
		-Dbuild-gtkhash=true
		-Dbuild-caja=false
		-Dbuild-nautilus=false
		-Dbuild-nemo=false
		-Dbuild-thunar=false
	)
	meson_src_configure
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
