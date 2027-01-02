# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

ASPELL_LANG="Catalan"
ASPELL_VERSION=6
MY_PN="${PN/aspell/aspell"${ASPELL_VERSION}"}"
MY_P="${MY_PN}-${PV}"

inherit aspell-dict-r1

HOMEPAGE="https://www.softcatala.org/"
SRC_URI="https://www.softcatala.org/pub/softcatala/aspell/${PV}/${MY_P}.tar.bz2"
S="${WORKDIR}/${MY_P}"

LICENSE="GPL-2+"
KEYWORDS="amd64"

DOCS=( "README" "doc/ChangeLog" )
