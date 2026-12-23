# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Manage several Ruby versions per user"
HOMEPAGE="https://github.com/rbenv/rbenv"
SRC_URI="https://github.com/rbenv/rbenv/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() { :; }

src_test() { :; }

src_install() {
	insinto /usr/share/rbenv
	doins -r libexec completions rbenv.d
	chmod +x "${ED}"/usr/share/rbenv/libexec/* || die
	dosym ../share/rbenv/libexec/rbenv /usr/bin/rbenv
	einstalldocs
}
