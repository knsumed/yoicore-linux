# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-mouse-touchpad"

inherit pantheon

DESCRIPTION="Mouse and touchpad page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libxml2:2=
	gui-libs/gtk:4
	pantheon-base/switchboard
"
RDEPEND="${DEPEND}"
