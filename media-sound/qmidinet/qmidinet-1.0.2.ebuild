# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="A MIDI Network Gateway via UDP/IP Multicast"
HOMEPAGE="https://qmidinet.sourceforge.io"
SRC_URI="
	https://downloads.sourceforge.net/qmidinet/qmidinet-${PV}.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtsvg:6
	media-libs/alsa-lib
	virtual/jack
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"
