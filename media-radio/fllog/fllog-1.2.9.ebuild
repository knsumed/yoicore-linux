# Copyright 2023-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Logbook application for amateur radio use"
HOMEPAGE="https://www.w1hkj.org"
SRC_URI="https://downloads.sourceforge.net/project/fldigi/${PN}/${P}.tar.gz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND=">=x11-libs/fltk-1.1.7"
RDEPEND="${DEPEND}
	x11-libs/libX11
"

src_configure() {
	local -x CONFIG_SHELL=${BASH}

	default
}
