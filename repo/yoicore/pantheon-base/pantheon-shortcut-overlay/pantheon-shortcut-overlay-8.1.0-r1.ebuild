# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Overlay listing the keyboard shortcuts of Pantheon"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	gui-libs/gtk:4
	x11-libs/pantheon-wayland
"
# yoiCore: it shows the shortcuts of gala and stops without their settings
RDEPEND="
	${DEPEND}
	pantheon-base/gala
"
