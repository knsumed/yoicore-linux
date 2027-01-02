# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="wallpapers"

inherit pantheon

DESCRIPTION="Wallpapers of elementary OS"

LICENSE="GPL-3"
KEYWORDS="amd64"

BDEPEND="
	gnome-base/librsvg:2
"
