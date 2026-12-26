# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="X.Org fontenc library"

KEYWORDS="amd64"

RDEPEND="virtual/zlib:="
DEPEND="${RDEPEND}
	x11-base/xorg-proto"

PATCHES=(
	"${FILESDIR}"/${PN}-1.1.10-header-guards.patch
)

src_configure() {
	local XORG_CONFIGURE_OPTIONS=(
		-Dwith-encodingsdir="${EPREFIX}/usr/share/fonts/encodings"
	)
	xorg-meson_src_configure
}
