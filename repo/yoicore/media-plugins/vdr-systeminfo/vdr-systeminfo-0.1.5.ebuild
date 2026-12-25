# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit vdr-plugin-2

DESCRIPTION="VDR Plugin: systeminfo"
HOMEPAGE="https://github.com/FireFlyVDR/vdr-plugin-systeminfo/"
SRC_URI="https://github.com/FireFlyVDR/vdr-plugin-systeminfo/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/vdr-plugin-systeminfo-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="media-video/vdr:="
RDEPEND=${DEPEND}"
	app-admin/hddtemp
	sys-apps/lm-sensors"

src_prepare() {
	vdr-plugin-2_src_prepare

	# before VDRINCDIR is set, this is an empty -I
	sed -i '/^INCLUDES += -I$(VDR/d' Makefile || die
}

src_install() {
	vdr-plugin-2_src_install

	insinto /usr/share/vdr/systeminfo/
	insopts -m0755
	doins "${FILESDIR}"/systeminfo.sh
}
