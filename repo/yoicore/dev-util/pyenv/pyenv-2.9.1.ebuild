# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Install and switch between several versions of Python"
HOMEPAGE="https://github.com/pyenv/pyenv"
SRC_URI="
	https://github.com/pyenv/pyenv/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	net-misc/curl
"

src_compile() {
	# optional C helper that makes "pyenv rehash" faster
	src/configure || die
	emake -C src
}

src_install() {
	insinto /usr/share/pyenv
	doins -r completions plugins pyenv.d
	exeinto /usr/share/pyenv/libexec
	doexe libexec/*
	fperms -R +x /usr/share/pyenv/plugins/python-build/bin /usr/share/pyenv/plugins/python-build/install.sh
	dosym ../share/pyenv/libexec/pyenv /usr/bin/pyenv
	local f
	for f in python-build pyenv-install pyenv-uninstall; do
		dosym ../share/pyenv/plugins/python-build/bin/${f} /usr/bin/${f}
	done
	doman man/man1/pyenv.1
	einstalldocs
}
