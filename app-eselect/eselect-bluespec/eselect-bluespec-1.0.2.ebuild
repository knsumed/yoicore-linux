# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Manages the /usr/bin/bsc (bluespec) symlink"
HOMEPAGE="https://github.com/vowstar/eselect-bluespec"
SRC_URI="https://github.com/vowstar/${PN}/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="app-admin/eselect"

src_prepare() {
	default
	eautoreconf
}
