# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="C library and tools for reading DICOM data sets"
HOMEPAGE="https://github.com/ImagingDataCommons/libdicom"
SRC_URI="
	https://github.com/ImagingDataCommons/libdicom/releases/download/v${PV}/libdicom-${PV}.tar.xz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/uthash
"
RDEPEND="${DEPEND}"

src_configure() {
	local emesonargs=(
		-Dtests=false
	)
	meson_src_configure
}
