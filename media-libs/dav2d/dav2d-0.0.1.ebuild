# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="AV2 decoder from VideoLAN"
HOMEPAGE="https://code.videolan.org/videolan/dav2d"
SRC_URI="
	https://code.videolan.org/videolan/dav2d/-/archive/${PV}/dav2d-${PV}.tar.bz2 -> ${P}.tar.bz2
"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-lang/nasm
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Denable_docs=false
		-Denable_examples=false
		-Denable_tests=false
	)
	meson_src_configure
}
