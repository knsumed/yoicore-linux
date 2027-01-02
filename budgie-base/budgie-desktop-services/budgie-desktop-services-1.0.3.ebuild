# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Display configuration service of the Budgie desktop"
HOMEPAGE="https://forge.moderndesktop.dev/BuddiesOfBudgie/budgie-desktop-services"
SRC_URI="https://forge.moderndesktop.dev/BuddiesOfBudgie/budgie-desktop-services/archive/${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/wayland
	>=dev-qt/qtbase-6.7:6=[dbus,wayland]
	kde-plasma/kwayland:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-cpp/toml11
	dev-libs/plasma-wayland-protocols
	dev-libs/wayland-protocols
	dev-util/wayland-scanner
	kde-frameworks/extra-cmake-modules:0
	virtual/pkgconfig
"
