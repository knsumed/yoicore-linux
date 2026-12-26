# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit gnome2-utils python-single-r1 xdg

DESCRIPTION="Launch websites as if they were applications"
HOMEPAGE="https://github.com/linuxmint/webapp-manager"
SRC_URI="
	https://github.com/linuxmint/webapp-manager/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	${PYTHON_DEPS}
	x11-libs/gtk+:3[introspection]
	x11-libs/xapp[introspection]
	$(python_gen_cond_dep '
		dev-python/beautifulsoup4[${PYTHON_USEDEP}]
		dev-python/configobj[${PYTHON_USEDEP}]
		dev-python/pillow[${PYTHON_USEDEP}]
		dev-python/pygobject:3[cairo,${PYTHON_USEDEP}]
		dev-python/setproctitle[${PYTHON_USEDEP}]
		dev-python/tldextract[${PYTHON_USEDEP}]
	')
"
BDEPEND="
	${PYTHON_DEPS}
	sys-devel/gettext
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_install() {
	insinto /
	doins -r etc usr
	fperms +x /usr/bin/webapp-manager /usr/lib/webapp-manager/webapp-manager.py
	python_fix_shebang "${ED}"/usr/lib/webapp-manager
	python_optimize "${ED}"/usr/lib/webapp-manager
	einstalldocs
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
