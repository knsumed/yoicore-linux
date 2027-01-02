# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Library that prints the standard error output in red"
HOMEPAGE="https://github.com/ku1ik/stderred"
SRC_URI="https://github.com/ku1ik/stderred/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

CMAKE_USE_DIR="${S}/src"

src_install() {
	cmake_src_install
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/stderred/stderred.sh"
}
