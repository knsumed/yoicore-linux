# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="OffiX' Drag'n'drop library"
HOMEPAGE="http://leb.net/offix"
SRC_URI="http://leb.net/offix/${PN}.${PV}.tgz"
S="${WORKDIR}/DND/DNDlib"

LICENSE="GPL-2 LGPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-libs/libICE
	x11-libs/libSM
	x11-libs/libX11
	x11-libs/libXaw
	x11-libs/libXmu
	x11-libs/libXt"
DEPEND="${RDEPEND}
	x11-base/xorg-proto"

PATCHES=(
	"${FILESDIR}"/${P}-gentoo.diff
	"${FILESDIR}"/Makefile-fix.patch
)

DOCS=(
	# README is useless
	CHANGELOG
)

src_configure() {
	tc-export CC RANLIB AR
	# Its C++ test has no return type for main; Clang cannot be told to accept that.
	export CXX="${CHOST}-g++ -fpermissive"
	econf --with-x
}
