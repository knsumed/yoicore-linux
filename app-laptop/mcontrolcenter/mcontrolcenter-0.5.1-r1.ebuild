# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake desktop xdg

DESCRIPTION="Fan and battery control for MSI laptops"
HOMEPAGE="https://github.com/dmitry-s93/MControlCenter"
SRC_URI="https://github.com/dmitry-s93/MControlCenter/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/MControlCenter-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[dbus,gui,network,widgets]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
"

src_install() {
	cmake_src_install

	# yoiCore: upstream's CMake files install only the two programs; the rest is in scripts/install.sh.
	dodir /usr/libexec
	mv "${ED}"/usr/bin/mcontrolcenter-helper "${ED}"/usr/libexec/ || die
	insinto /usr/share/dbus-1/system.d
	doins src/helper/mcontrolcenter-helper.conf
	insinto /usr/share/dbus-1/system-services
	doins src/helper/mcontrolcenter.helper.service
	domenu resources/mcontrolcenter.desktop
	doicon -s scalable resources/mcontrolcenter.svg
}
