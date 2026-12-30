# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Fill the terminal with panes of technical nonsense, as in the films"
HOMEPAGE="https://github.com/dustinkirkland/hollywood"
SRC_URI="https://github.com/dustinkirkland/hollywood/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
	sys-apps/util-linux
	sys-process/procps
"

src_prepare() {
	default

	# "wallstreet" shows news sites with newsboat, not the point of this package
	rm -r bin/wallstreet lib/wallstreet share/wallstreet || die
	rm share/man/man1/wallstreet.1 || die
}

src_install() {
	dobin bin/hollywood
	exeinto /usr/lib/hollywood
	doexe lib/hollywood/*
	insinto /usr/share
	doins -r share/hollywood
	doman share/man/man1/hollywood.1
	einstalldocs
}

pkg_postinst() {
	elog "It shows more with some of these: app-misc/cmatrix sys-process/htop"
	elog "sys-process/atop net-analyzer/bmon app-admin/ccze media-gfx/jp2a"
}
