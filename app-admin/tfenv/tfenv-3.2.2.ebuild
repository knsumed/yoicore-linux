# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Version manager for Terraform"
HOMEPAGE="https://github.com/tfutils/tfenv"
SRC_URI="https://github.com/tfutils/tfenv/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-arch/unzip
	app-shells/bash
	net-misc/curl
"

src_install() {
	insinto /usr/libexec/tfenv
	doins -r lib share CHANGELOG.md
	exeinto /usr/libexec/tfenv/bin
	doexe bin/*
	exeinto /usr/libexec/tfenv/libexec
	doexe libexec/*
	dosym ../libexec/tfenv/bin/tfenv /usr/bin/tfenv
	dosym ../libexec/tfenv/bin/terraform /usr/bin/terraform
	einstalldocs
}

pkg_postinst() {
	elog "Set TFENV_CONFIG_DIR to a directory that you can write to, for example ~/.tfenv."
}
