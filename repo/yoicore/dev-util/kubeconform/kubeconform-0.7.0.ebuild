# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="FAST Kubernetes manifests validator, with support for Custom Resources!"
HOMEPAGE="https://github.com/yannh/kubeconform"

SRC_URI="
	https://github.com/yannh/kubeconform/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.24
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/kubeconform
}

src_install() {
	dobin bin/*
	einstalldocs
}
