# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="ef3fb52ea37f57170a5e91b266ed9a449de9d2e9"

inherit toolchain-funcs

DESCRIPTION="On-screen display of volume and brightness for Wayland"
HOMEPAGE="https://github.com/System64fumo/syshud"
SRC_URI="https://github.com/System64fumo/syshud/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/syshud-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-cpp/gtkmm:4.0
	dev-libs/libevdev
	gui-libs/gtk4-layer-shell
	media-video/wireplumber:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	emake CXX="$(tc-getCXX)"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}
