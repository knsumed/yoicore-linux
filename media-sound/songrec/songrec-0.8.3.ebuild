# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
"

LLVM_COMPAT=( {18..22} )
RUST_MIN_VER="1.92.0"

inherit cargo llvm-r2 meson xdg

DESCRIPTION="An open-source Shazam client for Linux, written in Rust"
HOMEPAGE="https://github.com/marin-m/SongRec"
SRC_URI="
	${CARGO_CRATE_URIS}
	https://github.com/marin-m/SongRec/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/setotau/gentoo-crate-tarballs/releases/download/${P}/${P}-crates.tar.xz
"

S="${WORKDIR}/SongRec-${PV}"
# License set may be more restrictive as OR is not respected
# use cargo-license for a more accurate license picture
LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD GPL-3+ ISC MIT
	MPL-2.0 Unicode-3.0 Unlicense ZLIB
"
SLOT="0"
KEYWORDS="amd64"
DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/alsa-lib
	media-video/ffmpeg
	dev-libs/openssl
	media-libs/libpulse
	net-libs/libsoup:3.0
	media-video/pipewire
	sys-apps/dbus
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(llvm_gen_dep '
		llvm-core/clang:${LLVM_SLOT}=
	')
	virtual/pkgconfig
"

pkg_setup() {
	llvm-r2_pkg_setup
	rust_pkg_setup
}

src_configure() {
	export PKG_CONFIG_ALLOW_CROSS=1

	meson_src_configure
	ln -s "${CARGO_HOME}" "${BUILD_DIR}/cargo" || die
}

src_install() {
	meson_src_install
}
