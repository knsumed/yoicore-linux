# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Read Microsoft Outlook .pst files, convert them to mbox or ldif"
HOMEPAGE="https://www.five-ten-sg.com/libpst"
SRC_URI="
	https://www.five-ten-sg.com/libpst/packages/libpst-${PV}.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gnome-extra/libgsf:=
	sys-libs/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

# Linked by the program.
RDEPEND+=" media-libs/gd:="
DEPEND+=" media-libs/gd:="

src_configure() {
	econf --enable-libpst-shared --disable-static --disable-python
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
