# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit unpacker xdg

DESCRIPTION="Archive manager for more than 200 formats, with a window"
HOMEPAGE="https://peazip.github.io/"
SRC_URI="https://github.com/peazip/PeaZip/releases/download/${PV}/peazip_${PV}.LINUX.Qt6-1_amd64.deb"
S="${WORKDIR}"

LICENSE="LGPL-3 GPL-2 GPL-3 BSD MIT public-domain unRAR"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	dev-libs/libqt6pas:=
	dev-qt/qtbase:6
	x11-libs/libX11
"

QA_PREBUILT="*"

src_prepare() {
	default

	# Another package has this library
	rm usr/lib/libQt6Pas.so* usr/lib/peazip/libQt6Pas.so* || die
	# Needs libcurl, libgmp and ncurses of 2008
	rm -r usr/lib/peazip/res/bin/arc || die
	rm -r usr/share/peazip/batch || die
}

src_install() {
	dodir /usr/lib
	cp -a usr/lib/peazip "${ED}"/usr/lib/ || die
	dosym -r /usr/share/peazip /usr/lib/peazip/res/share
	dosym -r /usr/lib/peazip/peazip /usr/bin/peazip

	insinto /usr/share
	doins -r usr/share/{applications,icons,peazip,pixmaps}
	dodoc usr/share/doc/peazip/readme_Linux.txt
}
