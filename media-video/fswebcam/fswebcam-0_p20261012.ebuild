# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="8fad43f078d849ad55e0af1e4b93a8c54508019d"

DESCRIPTION="Take pictures with a webcam from the command line"
HOMEPAGE="https://github.com/fsphil/fswebcam"
SRC_URI="https://github.com/fsphil/fswebcam/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/fswebcam-${COMMIT}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/gd[jpeg,png,truetype]
"
RDEPEND="${DEPEND}"
