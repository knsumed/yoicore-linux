# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Tracks your most used directories, based on 'frecency'"
HOMEPAGE="https://github.com/rupa/z"
SRC_URI="
	https://github.com/rupa/z/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="WTFPL-2"
SLOT="0"
KEYWORDS="amd64"

src_prepare() {
	default
	sed -i -e "s:/path/to/z.sh:${EPREFIX}/usr/share/z/z.sh:g" z.1 || die
}

src_compile() { :; }

src_install() {
	insinto /usr/share/z
	doins z.sh
	doman z.1
	einstalldocs
}

pkg_postinst() {
	elog "Add this to your ~/.bashrc or ~/.zshrc: . ${EPREFIX}/usr/share/z/z.sh"
}
