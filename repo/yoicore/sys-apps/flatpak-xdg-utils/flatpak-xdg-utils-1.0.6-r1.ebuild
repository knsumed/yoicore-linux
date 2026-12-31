# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Utilities for containerized apps to launch programs outside the container"
HOMEPAGE="https://github.com/flatpak/flatpak-xdg-utils"
SRC_URI="
	https://github.com/flatpak/flatpak-xdg-utils/releases/download/${PV}/flatpak-xdg-utils-${PV}.tar.xz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_install() {
	meson_src_install
	# yoiCore: for the PATH of a container; outside, xdg-open is x11-misc/xdg-utils
	dodir /usr/lib/flatpak-xdg-utils
	mv "${ED}"/usr/bin/xdg-{email,open} "${ED}"/usr/lib/flatpak-xdg-utils/ || die
}
