# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Fully feature complete YAML parser and emitter"
HOMEPAGE="https://pantoniou.github.io/libfyaml"
SRC_URI="
	https://github.com/pantoniou/libfyaml/releases/download/v${PV}/libfyaml-${PV}.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	# no switch: it links the Blocks runtime of Clang when installed
	sed -i 's/-lBlocksRuntime/-lno-blocks/' configure || die
	econf --disable-static --without-libclang
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
