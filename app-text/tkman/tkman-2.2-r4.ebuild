# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop

DESCRIPTION="Graphical, hypertex man and info page browser"
HOMEPAGE="https://sourceforge.net/projects/tkman/"
SRC_URI="https://downloads.sourceforge.net/project/${PN}/${PN}/${PV}/${P}.tar.gz"

LICENSE="Artistic"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=app-text/rman-3.1
	>=dev-lang/tcl-8.4:=
	>=dev-lang/tk-8.4:=
"
RDEPEND="${DEPEND}"

PATCHES=(
	"${FILESDIR}"/${PN}-2.2-gentoo.diff \
	"${FILESDIR}"/${PN}-CVE-2008-5137.diff
)

src_prepare() {
	default
	# yoiCore: Tk 8.6 refuses tab stops left of the start, as in the window
	# before it has its size.
	sed -i 's/^\tset rm \[expr .*/&\n\tif {$rm<=150} return/' gui.tcl || die
}

src_install() {
	local DOCS=( ANNOUNCE-tkman.txt CHANGES README-tkman )
	local HTML_DOCS=( manual.html )

	dodir /usr/bin
	default

	doicon contrib/TkMan.gif

	domenu "${FILESDIR}"/tkman.desktop
}
