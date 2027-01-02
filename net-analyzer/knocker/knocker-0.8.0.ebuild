# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit toolchain-funcs

DESCRIPTION="Knocker is an easy to use security port scanner written in C"
HOMEPAGE="https://knocker.sourceforge.net"
SRC_URI="https://downloads.sourceforge.net/${PN}/${P}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

PATCHES=(
	"${FILESDIR}"/${PN}-0.8.0-fency.patch
	"${FILESDIR}"/${PN}-0.7.1-knocker_user_is_root.patch
)

DOCS=( AUTHORS BUGS ChangeLog NEWS README TO-DO )

BDEPEND="dev-build/automake"

src_prepare() {
	default
	# Links to an automake that is long gone.
	cp --remove-destination "${BROOT}"/usr/share/automake-*/{install-sh,missing,mkinstalldirs} . || die
}

src_configure() {
	tc-export CC
	default
}
