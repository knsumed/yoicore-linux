# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit ecm python-single-r1

DESCRIPTION="Client for YouTube Music"
HOMEPAGE="https://apps.kde.org/audiotube"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/audiotube-${PV}.tar.xz
"

LICENSE="GPL-2+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-db/futuresql
	dev-libs/kirigami-addons:6
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtimageformats:6
	dev-qt/qtmultimedia:6
	dev-qt/qtsvg:6
	kde-frameworks/kconfig:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/ki18n:6
	kde-frameworks/kirigami:6
	kde-frameworks/kwindowsystem:6
	kde-frameworks/purpose:6
	media-libs/gst-plugins-bad:1.0
	media-libs/gst-plugins-good:1.0
	net-misc/yt-dlp
"
RDEPEND="
	${DEPEND}
	$(python_gen_cond_dep '
		dev-python/ytmusicapi[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
"
BDEPEND="
	${PYTHON_DEPS}
	dev-libs/qcoro
	dev-python/pybind11
	virtual/pkgconfig
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"
