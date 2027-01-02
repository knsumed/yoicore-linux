# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="CLI for interacting with the Tekton CI/CD pipeline"
HOMEPAGE="https://github.com/tektoncd/cli"

SRC_URI="
	https://github.com/tektoncd/cli/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/cli-${PV}"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.20
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/tkn ./cmd/tkn
}

src_install() {
	dobin bin/*
	einstalldocs
}
