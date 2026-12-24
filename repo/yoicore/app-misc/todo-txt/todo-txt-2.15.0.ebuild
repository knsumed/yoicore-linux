# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit bash-completion-r1

DESCRIPTION="Command line to-do list in a plain text file"
HOMEPAGE="https://todotxt.org"
SRC_URI="
	https://github.com/todotxt/todo.txt-cli/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/todo.txt-cli-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
"

src_compile() {
	:
}

src_install() {
	# "make install" builds a release archive with Git: install by hand
	sed -e "s/.*@DEV_VERSION@.*/VERSION=\"${PV}\"/" todo.sh > "${T}"/todo.sh || die
	dobin "${T}"/todo.sh
	insinto /etc/todo
	newins todo.cfg config
	newbashcomp todo_completion todo.sh
	einstalldocs
}
