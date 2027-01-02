# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Test program for capturing input device events"
HOMEPAGE="https://gitlab.freedesktop.org/libevdev/evtest"
SRC_URI="https://gitlab.freedesktop.org/libevdev/evtest/-/archive/${P}/${PN}-${P}.tar.bz2"
S="${WORKDIR}/${PN}-${P}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	app-text/asciidoc
	app-text/xmlto
"

src_prepare() {
	default
	eautoreconf
}
