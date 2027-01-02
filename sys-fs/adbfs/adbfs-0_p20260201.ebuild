# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="277c08840da9d0a540983a704741f2660296d492"

inherit toolchain-funcs

DESCRIPTION="Mount the files of an Android device over ADB"
HOMEPAGE="https://github.com/spion/adbfs-rootless"
SRC_URI="https://github.com/spion/adbfs-rootless/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/adbfs-rootless-${COMMIT}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-fs/fuse:0
"
RDEPEND="${DEPEND}
	dev-util/android-tools
"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	emake CXX="$(tc-getCXX)" CXXFLAGS="${CXXFLAGS} $($(tc-getPKG_CONFIG) --cflags fuse)" LDFLAGS="${LDFLAGS} $($(tc-getPKG_CONFIG) --libs fuse)"
}

src_install() {
	dobin adbfs
	einstalldocs
}
