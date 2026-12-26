# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Command line utility to store/restore ALSA and/or JACK connections to/from an XML file"
HOMEPAGE="http://aj-snapshot.sourceforge.net"
SRC_URI="
	https://downloads.sourceforge.net/aj-snapshot/aj-snapshot-${PV}.tar.bz2
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/mxml:0
	virtual/jack
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
