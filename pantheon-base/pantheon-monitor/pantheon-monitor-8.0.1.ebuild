# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="System monitor of the Pantheon desktop"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/json-glib
	dev-libs/libgee:0.8=
	dev-libs/live-chart
	gnome-base/libgtop:2=
	gui-libs/gtk:4[X]
	gui-libs/libadwaita:1[vala]
	sys-apps/flatpak
	sys-apps/pciutils
	sys-fs/udisks:2
	x11-libs/libX11
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-lang/sassc
"

PATCHES=( "${FILESDIR}"/${PN}-no-xnvctrl.patch )

src_prepare() {
	pantheon_src_prepare
	# yoiCore: dev-libs/live-chart is used, never the bundled download.
	rm -f subprojects/*.wrap || die
}
