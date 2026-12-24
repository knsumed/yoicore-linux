# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Fedora Media Writer: write bootable images to USB drives"
HOMEPAGE="https://github.com/FedoraQt/MediaWriter"
SRC_URI="
	https://github.com/FedoraQt/MediaWriter/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/MediaWriter-${PV}"

LICENSE="GPL-2+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/xz-utils
	dev-qt/qtbase:6[dbus,gui,network,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtsvg:6
"
RDEPEND="
	${DEPEND}
	sys-fs/udisks
"
