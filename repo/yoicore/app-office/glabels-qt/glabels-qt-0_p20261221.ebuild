# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="0f8bad33b5a96bb10c72b52dd465812b24a57b85"

inherit cmake xdg

DESCRIPTION="Design labels and business cards"
HOMEPAGE="https://github.com/j-evins/glabels-qt"
SRC_URI="https://github.com/j-evins/glabels-qt/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/glabels-qt-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[concurrent,gui,widgets,xml]
	dev-qt/qtsvg:6
	media-gfx/qrencode:=
	media-libs/zint:=
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
"
