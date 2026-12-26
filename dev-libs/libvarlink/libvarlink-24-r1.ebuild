# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit flag-o-matic meson

DESCRIPTION="C implementation of the Varlink protocol and command line tool"
HOMEPAGE="https://github.com/varlink/libvarlink"
SRC_URI="https://github.com/varlink/libvarlink/archive/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"
RESTRICT+=" test"

BDEPEND="virtual/pkgconfig"

src_configure() {
	# meson.build has -Werror; strchr() of a const string is const since glibc 2.43
	append-cflags -Wno-error=incompatible-pointer-types-discards-qualifiers
	meson_src_configure
}
