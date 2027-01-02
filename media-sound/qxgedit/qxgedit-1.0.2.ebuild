# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="GUI for editing MIDI System Exclusive files for XG devices (eg. Yamaha DB50XG)"
HOMEPAGE="https://qxgedit.sourceforge.io"
SRC_URI="
	https://downloads.sourceforge.net/qxgedit/qxgedit-${PV}.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtsvg:6
	media-libs/alsa-lib
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"
