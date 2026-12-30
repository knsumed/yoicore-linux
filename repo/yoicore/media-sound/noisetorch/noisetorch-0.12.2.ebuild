# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop fcaps go-module toolchain-funcs xdg

# Submodules of the release
RINGBUF_COMMIT="2037560fb90dea5d2538611d983964d790bdbac2"
RNNOISE_COMMIT="1cbdbcf1283499bbb2230a6b0f126eb9b236defd"
DESCRIPTION="Virtual microphone that takes the noise out of your voice"
HOMEPAGE="https://github.com/noisetorch/NoiseTorch"
SRC_URI="
	https://github.com/noisetorch/NoiseTorch/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	https://github.com/noisetorch/c-ringbuf/archive/${RINGBUF_COMMIT}.tar.gz
		-> noisetorch-c-ringbuf-${RINGBUF_COMMIT}.tar.gz
	https://github.com/noisetorch/rnnoise/archive/${RNNOISE_COMMIT}.tar.gz
		-> noisetorch-rnnoise-${RNNOISE_COMMIT}.tar.gz
"
S="${WORKDIR}/NoiseTorch-${PV}"

LICENSE="GPL-3 BSD CC0-1.0"
# Dependent module licenses
LICENSE+=" BSD BSD-2 MIT Unlicense"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="|| (
	media-video/pipewire
	media-libs/libpulse
)"

FILECAPS=( cap_sys_resource usr/bin/noisetorch )

src_prepare() {
	default
	rmdir c/c-ringbuf c/rnnoise || die
	mv "${WORKDIR}"/c-ringbuf-${RINGBUF_COMMIT} c/c-ringbuf || die
	mv "${WORKDIR}"/rnnoise-${RNNOISE_COMMIT} c/rnnoise || die
	sed -e "s/-Werror -O2/${CFLAGS}/" -e "s/-shared/${LDFLAGS} -shared/" -i c/ladspa/Makefile || die
}

src_compile() {
	emake -C c/ladspa CC="$(tc-getCC)"
	ego generate
	CGO_ENABLED=0 ego build -ldflags "-X main.version=v${PV}" -o noisetorch .
}

src_install() {
	dobin noisetorch
	domenu assets/noisetorch.desktop
	doicon -s 256 assets/icon/noisetorch.png
	einstalldocs
}

pkg_postinst() {
	fcaps_pkg_postinst
	xdg_pkg_postinst
}
