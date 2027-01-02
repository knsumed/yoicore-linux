# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Audio session manager"
HOMEPAGE="https://github.com/jackaudio/new-session-manager"
SRC_URI="
	https://github.com/jackaudio/new-session-manager/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/liblo
	virtual/jack
	x11-libs/cairo
	x11-libs/fltk:1
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
