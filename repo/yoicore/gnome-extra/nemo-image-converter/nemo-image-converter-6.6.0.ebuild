# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Resize and rotate pictures from the file manager Nemo"
HOMEPAGE="https://github.com/linuxmint/nemo-extensions"
SRC_URI="https://github.com/linuxmint/nemo-extensions/archive/${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/nemo-extensions-${PV}/${PN}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gnome-extra/nemo
	x11-libs/gtk+:3
"
RDEPEND="
	${DEPEND}
	virtual/imagemagick-tools
"
BDEPEND="virtual/pkgconfig"
