# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson vala xdg

DESCRIPTION="Simple, efficient application for small manipulations in PDF files using Ghostscript"
HOMEPAGE="https://github.com/muriloventuroso/pdftricks"
SRC_URI="
	https://github.com/muriloventuroso/pdftricks/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-text/ghostscript-gpl
	dev-libs/glib:2
	dev-libs/granite6
	virtual/imagemagick-tools
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	virtual/pkgconfig
"

src_prepare() {
	# i18n.merge_file() has no name as its first argument any more
	sed -i -e "/^    'desktop',\$/d" -e "/^    'appdata',\$/d" data/meson.build || die
	default
	vala_setup
}
