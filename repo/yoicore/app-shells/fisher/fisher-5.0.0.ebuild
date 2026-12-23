# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Plugin manager for fish"
HOMEPAGE="https://github.com/jorgebucaran/fisher"
SRC_URI="https://github.com/jorgebucaran/fisher/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/fish
"

src_install() {
	local d
	for d in completions conf.d functions; do
		[[ -d ${d} ]] || continue
		insinto /usr/share/fish/vendor_${d%.d}.d
		doins -r ${d}/.
	done
	einstalldocs
}
