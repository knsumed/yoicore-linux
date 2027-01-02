# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit python-any-r1

DESCRIPTION="Mint-X and Mint-Y themes of Linux Mint"
HOMEPAGE="https://github.com/linuxmint/mint-themes"
SRC_URI="
	https://github.com/linuxmint/mint-themes/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	$(python_gen_any_dep 'dev-python/libsass[${PYTHON_USEDEP}]')
	${PYTHON_DEPS}
"

python_check_deps() {
	python_has_version "dev-python/libsass[${PYTHON_USEDEP}]"
}

src_prepare() {
	default
	python_fix_shebang generate-themes.py
}

src_compile() {
	# the script ignores the failures of the commands that it runs
	emake
	[[ -s usr/share/themes/Mint-Y/gtk-3.0/gtk.css ]] || die "themes not built"
}

src_install() {
	insinto /usr/share
	doins -r usr/share/themes
	einstalldocs
}
