# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Command-line tool (+ C library) for converting SAS, Stata, and SPSS files"
HOMEPAGE="https://github.com/WizardMac/ReadStat"
SRC_URI="
	https://github.com/WizardMac/ReadStat/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/ReadStat-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	sed -i -e "s/ -Werror//; s/-pedantic-errors/-pedantic/" Makefile.am || die
	eautoreconf
}
