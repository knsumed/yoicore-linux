# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Get the text out of pictures, scans and PDF files, with Tesseract"
HOMEPAGE="https://github.com/manisandro/gImageReader"
SRC_URI="https://github.com/manisandro/gImageReader/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/gImageReader-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-text/djvu:=
	app-text/enchant:2
	app-text/podofo:=
	app-text/poppler:=[qt6]
	app-text/qtspell:=
	app-text/tesseract:=
	dev-libs/quazip:=
	dev-qt/qtbase:6[concurrent,dbus,gui,network,widgets,xml]
	llvm-runtimes/openmp
	media-gfx/sane-backends
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/intltool
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DINTERFACE_TYPE=qt6
		-DENABLE_VERSIONCHECK=0
		-DMANUAL_DIR="share/doc/${PF}"
	)
	cmake_src_configure
}
