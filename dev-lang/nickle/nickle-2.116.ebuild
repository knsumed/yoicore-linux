# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="A programming language based prototyping environment with powerful programming and scripting capabilities"
HOMEPAGE="https://nickle.org"
SRC_URI="
	https://nickle.org/release/nickle-${PV}.tar.xz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/readline:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
