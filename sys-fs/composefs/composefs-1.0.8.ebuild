# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic meson

DESCRIPTION="A file system for mounting container images"
HOMEPAGE="https://github.com/containers/composefs"
SRC_URI="
	https://github.com/containers/composefs/releases/download/v${PV}/composefs-${PV}.tar.xz
"

LICENSE="LGPL-2.1+ GPL-2+ GPL-3+ Apache-2.0 BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	sys-fs/fuse:3=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Dfuse=enabled
		-Dman=disabled # go-md2man
	)
	# upstream makes this warning an error; C23 strchr() keeps const
	append-cflags -Wno-error=incompatible-pointer-types-discards-qualifiers
	meson_src_configure
}
