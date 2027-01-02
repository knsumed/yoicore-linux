# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="System tray dockapp for window managers supporting docking"
HOMEPAGE="https://peksystray.sourceforge.net/"
SRC_URI="https://downloads.sourceforge.net/${PN}/${P}.tar.bz2"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="x11-libs/libX11
	x11-libs/libXt"

# Linked whenever the build finds them.
RDEPEND+=" x11-libs/libX11"
DEPEND+=" x11-libs/libX11"

PATCHES=( "${FILESDIR}/${P}-asneeded.patch" )

src_prepare() {
	default
	eautoreconf
}

src_install() {
	dobin src/peksystray
	default
}
