# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Application to split, merge, rotate and mix PDF files"
HOMEPAGE="https://scarpetta.eu/pdfmixtool"
SRC_URI="
	https://gitlab.com/scarpetta/pdfmixtool/-/archive/v${PV}/pdfmixtool-v${PV}.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/pdfmixtool-v${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-text/poppler[qt6]
	app-text/qpdf:=
	dev-qt/qtsvg:6
	virtual/imagemagick-tools
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"
