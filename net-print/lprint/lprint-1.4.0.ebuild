# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Label Printer Application"
HOMEPAGE="https://www.msweet.org/lprint"
SRC_URI="
	https://github.com/michaelrsweet/lprint/releases/download/v${PV}/lprint-${PV}.tar.gz
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	net-print/cups
	net-print/pappl
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
