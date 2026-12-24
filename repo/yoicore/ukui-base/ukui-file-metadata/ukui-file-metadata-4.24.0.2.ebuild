# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_DEB=2
UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Library that reads text and properties out of files, for the UKUI search"

LICENSE="GPL-3+ LGPL-2.1+ LGPL-3"

DEPEND="
	app-i18n/uchardet
	app-text/poppler:=[qt6]
	app-text/tesseract:=
	dev-qt/qtbase:6[gui,widgets,xml]
	media-libs/leptonica:=
	media-libs/taglib:=
	media-video/ffmpeg:=
	virtual/minizip:=
"
RDEPEND="${DEPEND}"
