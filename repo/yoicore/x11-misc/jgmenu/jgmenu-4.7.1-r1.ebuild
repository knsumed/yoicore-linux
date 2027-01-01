# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs xdg

DESCRIPTION="Simple, independent, contemporary-looking X11 menu, designed for scripting, ricing and tweaking"
HOMEPAGE="https://github.com/jgmenu/jgmenu"
SRC_URI="
	https://github.com/jgmenu/jgmenu/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/libxml2:=
	gnome-base/librsvg:2
	lxde-base/menu-cache:=
	x11-libs/cairo[X]
	x11-libs/libX11
	x11-libs/libXrandr
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	xdg_src_prepare
	# yoiCore: there is no systemctl
	sed -i 's/systemctl/loginctl/' src/jgmenu-init.sh src/jgmenu-themes.sh || die
}

src_configure() {
	tc-export CC PKG_CONFIG
	# not autoconf
	./configure --prefix="${EPREFIX}"/usr --with-lx --with-pmenu || die
}
