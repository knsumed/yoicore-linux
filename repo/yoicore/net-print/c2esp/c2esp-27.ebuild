# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DESCRIPTION="A CUPS filter for Kodak ESP printers"
HOMEPAGE="https://sourceforge.net/projects/cupsdriverkodak"
SRC_URI="https://downloads.sourceforge.net/cupsdriverkodak/files/${P}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND=">=media-libs/jbigkit-2.0-r1:=
	>=net-print/cups-1.6
	net-print/libcupsfilters
	net-print/libppd
	virtual/zlib:="

RDEPEND="${DEPEND}"

PATCHES=(
	"${FILESDIR}"/${P}-missing-includes.patch
	"${FILESDIR}"/${P}-fno-common.patch
)

src_prepare() {
	default
	# names and arguments of cups-filters 2
	sed -i -E \
		-e 's/cups_(lut|dither|cmyk)_t/cf_\1_t/g' \
		-e 's/cups(DitherNew|DitherDelete|DitherLine|LutDelete|CMYKDoRGB)\(/cf\1(/g' \
		-e 's/cupsLutNew\((.*)\);/cfLutNew(\1, NULL, NULL);/' \
		-e 's/cupsCMYKLoad\((.*)\);/ppdCMYKLoad(\1, NULL, NULL);/' \
		-e 's:^#include <cupsfilters/driver.h>.*:#include <cupsfilters/driver.h>\n#include <ppd/ppd.h>:' \
		src/c2esp.c || die
}

src_configure() {
	# Don't trust cups-config in case ROOT!=/.

	ac_cv_search_cupsDitherNew=-lcupsfilters LIBS="-lppd" econf \
		--with-cupsfilterdir="${EPREFIX}"/usr/libexec/cups/filter \
		--with-cupsdatadir="${EPREFIX}"/usr/share/cups
}
