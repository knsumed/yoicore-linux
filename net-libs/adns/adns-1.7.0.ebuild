# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="An asyncronous replacement resolver library"
HOMEPAGE="https://www.chiark.greenend.org.uk/~ian/adns"
SRC_URI="
	https://www.chiark.greenend.org.uk/~ian/adns/ftp/adns-${PV}.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	# DESTDIR is applied here and again in every install rule
	sed -i 's/^ifneq (\$(DESTDIR),)/ifneq (,)/' common.make.in || die
}
