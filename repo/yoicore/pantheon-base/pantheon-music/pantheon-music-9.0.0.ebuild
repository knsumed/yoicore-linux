# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Music player of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	media-libs/gst-plugins-base:1.0
	media-libs/gstreamer:1.0
"
RDEPEND="
	${DEPEND}
	media-libs/gst-plugins-good:1.0
"
