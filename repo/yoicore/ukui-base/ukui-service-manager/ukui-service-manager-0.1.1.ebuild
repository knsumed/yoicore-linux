# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Starts the UKUI services that are plug-ins"
S="${WORKDIR}/${PN}"

LICENSE="GPL-3+"

DEPEND="
	dev-qt/qtbase:6[dbus,gui]
"
RDEPEND="${DEPEND}"
