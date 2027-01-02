# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Configurable prompt for fish"
HOMEPAGE="https://github.com/IlanCosman/tide"
SRC_URI="https://github.com/IlanCosman/tide/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/fish
"

# The Makefile only serves development and downloads its tools.
src_compile() { :; }

src_install() {
	local d
	for d in completions conf.d functions; do
		[[ -d ${d} ]] || continue
		insinto /usr/share/fish/vendor_${d%.d}.d
		doins -r ${d}/.
	done
	einstalldocs
}
