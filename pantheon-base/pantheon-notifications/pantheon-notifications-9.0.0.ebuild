# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Notification server of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/wayland
	gui-libs/gtk:4[wayland]
	gui-libs/libadwaita:1[vala]
	media-libs/libcanberra
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/wayland-scanner
"
