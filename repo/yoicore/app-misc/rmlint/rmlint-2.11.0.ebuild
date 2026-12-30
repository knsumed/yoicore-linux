# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit python-any-r1 scons-utils toolchain-funcs

DESCRIPTION="Find duplicate files and other clutter, and write a script that removes it"
HOMEPAGE="https://github.com/sahib/rmlint"
SRC_URI="https://github.com/sahib/rmlint/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/json-glib
	sys-apps/util-linux
	virtual/libelf:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(python_gen_any_dep 'dev-python/sphinx[${PYTHON_USEDEP}]')
	sys-devel/gettext
	virtual/pkgconfig
"

python_check_deps() {
	python_has_version "dev-python/sphinx[${PYTHON_USEDEP}]"
}

src_configure() {
	tc-export CC AR NM RANLIB
	# FORCE: without -Werror.  shortcut: no window ("shredder"), add it with
	# distutils when someone asks.
	MYSCONS=(
		PREFIX="${EPREFIX}"/usr
		LIBDIR=$(get_libdir)
		FORCE=1
		VERBOSE=1
		--without-gui
	)
}

src_compile() {
	escons "${MYSCONS[@]}"
}

src_install() {
	escons "${MYSCONS[@]}" DESTDIR="${D}" install
	einstalldocs
}
