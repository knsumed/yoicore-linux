# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson vala

DESCRIPTION="Notification daemon for volume and brightness keys on Wayland"
HOMEPAGE="https://github.com/misterdanb/avizo"
SRC_URI="https://github.com/misterdanb/avizo/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk-layer-shell[introspection]
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}
	app-misc/brightnessctl
	media-sound/pamixer
"
BDEPEND="
	$(vala_depend)
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
}
