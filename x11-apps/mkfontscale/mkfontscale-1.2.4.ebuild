# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="create an index of scalable font files for X"

KEYWORDS="amd64"

RDEPEND="
	x11-libs/libfontenc
	media-libs/freetype:2
	virtual/zlib:=
	app-arch/bzip2"
DEPEND="${RDEPEND}
	x11-base/xorg-proto"

src_configure() {
	local XORG_CONFIGURE_OPTIONS=(
		-Dbzip2=true
	)
	xorg-meson_src_configure
}
