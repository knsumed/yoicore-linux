# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="A command line tool that facilitates continuous development for Kubernetes applications"
HOMEPAGE="https://github.com/GoogleContainerTools/skaffold"

SRC_URI="
	https://github.com/GoogleContainerTools/skaffold/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.27.1
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/skaffold
}

src_install() {
	dobin bin/*
	einstalldocs
}
