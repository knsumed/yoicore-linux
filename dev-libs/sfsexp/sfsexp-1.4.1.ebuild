# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Small Fast S-Expression Library"
HOMEPAGE="https://github.com/mjsottile/sfsexp"
SRC_URI="
	https://github.com/mjsottile/sfsexp/releases/download/v${PV}/sfsexp-${PV}.tar.gz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"
