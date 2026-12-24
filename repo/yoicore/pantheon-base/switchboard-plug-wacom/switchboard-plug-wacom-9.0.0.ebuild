# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-wacom"

inherit pantheon

DESCRIPTION="Graphics tablet page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libgudev:=
	dev-libs/libwacom:=
	gui-libs/gtk:4[wayland]
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
"
RDEPEND="${DEPEND}"
