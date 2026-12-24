# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Installer for downloaded Flatpak applications"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libxml2:2=
	gui-libs/gtk:4
	sys-apps/flatpak
"
RDEPEND="${DEPEND}"
