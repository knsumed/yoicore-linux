# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

ECM_HANDBOOK="optional"
KFMIN=6.27.0
inherit ecm gear.kde.org

DESCRIPTION="KDE Development Scripts"

LICENSE="GPL-2" # TODO: CHECK
SLOT="6"
KEYWORDS="amd64"
IUSE=""

RDEPEND="
	app-arch/advancecomp
	dev-build/make
	dev-perl/XML-DOM
	dev-vcs/cvs
	dev-vcs/subversion
	media-gfx/optipng
"

src_prepare() {
	ecm_src_prepare

	# bug 275069
	sed -e 's:colorsvn::' -i CMakeLists.txt || die
}

src_install() {
	ecm_src_install

	# Python 2 only
	rm "${ED}"/usr/bin/kde-systemsettings-tree.py || die
}
