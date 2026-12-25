# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Collection of server-side decoration themes for labwc"
HOMEPAGE="https://github.com/labwc/labwc-themes"
SRC_URI="
	https://github.com/labwc/labwc-themes/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="CC-BY-SA-4.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"
