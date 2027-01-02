# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Package manager for Jsonnet"
HOMEPAGE="https://github.com/jsonnet-bundler/jsonnet-bundler"

SRC_URI="
	https://github.com/jsonnet-bundler/jsonnet-bundler/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD BSD-2 ISC MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.27.0
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/jb -ldflags "-X main.Version=v${PV}" ./cmd/jb
}

src_install() {
	dobin bin/*
	einstalldocs
}
