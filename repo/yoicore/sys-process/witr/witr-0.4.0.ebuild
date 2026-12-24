# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Explain why a process, service or port is running"
HOMEPAGE="https://github.com/pranshuparmar/witr"

SRC_URI="
	https://github.com/pranshuparmar/witr/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD BSD-2 MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} -ldflags "-X github.com/pranshuparmar/witr/internal/version.Version=v${PV}" .
}

src_install() {
	dobin bin/*
	einstalldocs
}
