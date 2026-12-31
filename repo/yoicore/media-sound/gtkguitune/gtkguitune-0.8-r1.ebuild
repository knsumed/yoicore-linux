# Copyright 1999-2020 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit desktop flag-o-matic xdg

DESCRIPTION="A guitar tuning program that uses Schmitt-triggering for quick feedback"
HOMEPAGE="https://wiki.gentoo.org/wiki/No_homepage"
SRC_URI="mirror://gentoo/${PN}-gtk2-${PV}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-cpp/glibmm:2
	dev-cpp/gtkmm:2.4
	dev-libs/libsigc++:2"
DEPEND="${RDEPEND}"
# yoiCore: it only knows /dev/dsp, which our kernel does not have
RDEPEND+=" media-libs/alsa-oss"
BDEPEND="virtual/pkgconfig"

S="${WORKDIR}/${PN}"

src_prepare() {
	default

	# the declaration has no default argument
	sed -i 's/str = 0)/str)/' lcdview.cc || die
}

src_configure() {
	# improperly packaged tarball, contains object code
	emake distclean

	# yoiCore: aoss does not catch the __open_2 of fortified programs
	append-flags -D_FORTIFY_SOURCE=0
	default
}

src_install() {
	default
	make_desktop_entry "aoss gtkguitune" Guitune guitune_logo
}
