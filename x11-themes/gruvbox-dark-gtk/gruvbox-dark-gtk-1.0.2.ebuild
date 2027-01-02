# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Dark Gruvbox theme for GTK 2 and GTK 3"
HOMEPAGE="https://github.com/jmattheis/gruvbox-dark-gtk"
SRC_URI="https://github.com/jmattheis/gruvbox-dark-gtk/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/gtk-engines-murrine
"

src_install() {
	insinto /usr/share/themes/gruvbox-dark-gtk
	doins -r assets gtk-2.0 gtk-3.0 gtk-3.20 index.theme metacity-1 xfwm4
	einstalldocs
}
