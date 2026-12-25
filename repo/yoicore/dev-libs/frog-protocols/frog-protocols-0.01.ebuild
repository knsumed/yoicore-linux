# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Frog protocols for Wayland"
HOMEPAGE="https://github.com/misyltoad/frog-protocols"
SRC_URI="
	https://github.com/misyltoad/frog-protocols/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"
