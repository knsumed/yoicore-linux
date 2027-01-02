# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="A free/libre COBOL compiler"
HOMEPAGE="https://gnucobol.sourceforge.io/"
SRC_URI="https://downloads.sourceforge.net/${PN}/$(ver_cut 1-2)/${P}.tar.xz"

LICENSE="GPL-3 LGPL-3 FDL-1.3"
SLOT="0"
KEYWORDS="amd64"
IUSE="berkdb json nls xml"

RDEPEND="
	dev-libs/gmp:=
	sys-libs/ncurses:=
	json? ( dev-libs/json-c:= )
	xml? ( dev-libs/libxml2:= )
	berkdb? ( sys-libs/db:5.3= )
"
DEPEND="${RDEPEND}"
BDEPEND="dev-build/libtool"

DOCS=( AUTHORS ChangeLog NEWS README README.md )

PATCHES=(
	"${FILESDIR}"/${PN}-3.1.2-gentoo.patch
	"${FILESDIR}"/${P}-libxml.patch
	"${FILESDIR}"/${P}-c23.patch
)

src_prepare() {
	default
	eautoreconf
	# yoiCore: cobc calls the compiler of the system with these flags, gcc refuses this one.
	sed -i -e '/^\tCOB_CFLAGS=.*-Qunused-arguments"$/d' configure || die
}

src_configure() {
	econf \
		$(use_with berkdb db) \
		$(use_with json) \
		$(use_with xml xml2) \
		$(use_enable nls) \
		--with-curses=ncursesw \
		CURSES_LIBS="$(ncursesw6-config --libs)"
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
