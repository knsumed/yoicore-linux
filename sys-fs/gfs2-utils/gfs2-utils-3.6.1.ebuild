# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools linux-info

DESCRIPTION="Shared-disk cluster file system"
HOMEPAGE="https://gitlab.com/linux-gfs2/gfs2-utils"
SRC_URI="https://gitlab.com/linux-gfs2/gfs2-utils/-/releases/${PV}/downloads/${P}.tar.gz"

LICENSE="GPL-2 LGPL-2.1"
SLOT="0"
KEYWORDS="amd64"

IUSE="nls test"
RESTRICT="!test? ( test )"

BDEPEND="dev-build/automake
		dev-build/automake
		dev-build/libtool
		dev-build/make
"
RDEPEND="virtual/zlib:=
		app-arch/bzip2
		sys-libs/ncurses
		sys-apps/util-linux
"

DEPEND="${RDEPEND}
		sys-devel/gettext
		sys-devel/bison
		sys-devel/flex
		test? ( dev-libs/check )
		sys-kernel/linux-headers
"

src_prepare() {
	eapply "${FILESDIR}"/gfs2_withdraw_helper.patch
	eapply "${FILESDIR}"/python3.patch

	sed -e '/^AM_CFLAGS=/s!\s*\$\(GDB_FLAGS\|OPT_CFLAGS\)!!g' \
		-e '/^AM_CPPFLAGS=/s!\s*\$OPT_CPPFLAGS!!' \
		-i configure.ac || die

	default

	eautoreconf
}

src_configure() {
			local econf_args
				econf_args=(
				bzip2_LIBS="-L/$(get_libdir) -lbz2"
				bzip2_CFLAGS="-I${prefix}/include"
				)
			ECONF_SOURCE="${S}" econf "${econf_args[@]}"

}
