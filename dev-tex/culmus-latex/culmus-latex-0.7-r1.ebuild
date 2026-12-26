# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit latex-package

DESCRIPTION="Culmus fonts support for latex"
HOMEPAGE="https://ivritex.sourceforge.net/"
# Current media-fonts/culmus has neither Nachlieli nor every Type 1 metric file: the fonts come from 0.105
FONTS_PV="0.105"
SRC_URI="
	https://downloads.sourceforge.net/ivritex/${P}_src.tar.gz -> ${P}.tar.gz
	https://downloads.sourceforge.net/culmus/culmus-${FONTS_PV}.tar.gz
	https://downloads.sourceforge.net/culmus/culmus-type1-${FONTS_PV}.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
IUSE="examples"

RDEPEND="virtual/latex-base"
DEPEND="${RDEPEND}"
BDEPEND="app-text/t1utils"

src_prepare() {
	default
	mkdir fonts || die
	cp "${WORKDIR}"/culmus-${FONTS_PV}/*.{afm,pfa} "${WORKDIR}"/culmus-type1-${FONTS_PV}/*.{afm,pfa} fonts || die
}

src_compile() {
	emake CULMUSDIR="${S}"/fonts
	echo "Map culmus.map" > ${PN}.cfg || die
}

src_install() {
	emake CULMUSDIR="${S}"/fonts \
		DESTDIR="${D}" \
		TEXMFROOT=/usr/share/texmf-site \
		pkginstall

	insinto /etc/texmf/updmap.d
	doins ${PN}.cfg

	dodoc README

	if use examples; then
		dodoc -r examples
		docompress -x /usr/share/doc/${PF}/examples
	fi
}
