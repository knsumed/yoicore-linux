# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Simple Signed Certificate Generator"
HOMEPAGE="https://github.com/sgallagher/sscg"
SRC_URI="
	https://github.com/sgallagher/sscg/archive/refs/tags/sscg-${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/sscg-sscg-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	dev-libs/popt
	sys-libs/talloc
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
