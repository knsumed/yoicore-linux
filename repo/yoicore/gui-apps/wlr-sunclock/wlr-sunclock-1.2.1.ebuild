# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="Displays a sunclock desktop widget using the layer shell protocol"
HOMEPAGE="https://github.com/sentriz/wlr-sunclock"
SRC_URI="
	https://github.com/sentriz/wlr-sunclock/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="LGPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/gobject-introspection
	dev-libs/wayland
	gnome-base/librsvg:2
	gui-libs/gtk4-layer-shell
	gui-libs/gtk:4
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
