# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Instrument file software library"
HOMEPAGE="https://github.com/swami/libinstpatch"
SRC_URI="
	https://github.com/swami/libinstpatch/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="LGPL-2.1"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	media-libs/libsndfile
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
