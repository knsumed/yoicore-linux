# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="A convertor for Microsoft Word, Excel, PowerPoint and RTF Files to text"
HOMEPAGE="https://www.wagner.pp.ru/~vitus/software/catdoc"
SRC_URI="
	http://ftp.wagner.pp.ru/pub/catdoc/catdoc-${PV}.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	econf --disable-wordview
}

src_install() {
	dodir /usr/share/man/man1
	# -j1: the directories are created by a separate target
	emake -j1 installroot="${D}" install
	einstalldocs
}
