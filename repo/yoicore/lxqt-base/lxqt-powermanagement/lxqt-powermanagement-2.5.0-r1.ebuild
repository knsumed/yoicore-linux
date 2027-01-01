# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

MY_PV="$(ver_cut 1-2)"

DESCRIPTION="LXQt daemon for power management and auto-suspend"
HOMEPAGE="
	https://lxqt-project.org/
	https://github.com/lxqt/lxqt-powermanagement/
"

if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/lxqt/${PN}.git"
else
	SRC_URI="https://github.com/lxqt/${PN}/releases/download/${PV}/${P}.tar.xz"
	KEYWORDS="amd64"
fi

LICENSE="LGPL-2.1 LGPL-2.1+"
SLOT="0"

BDEPEND="
	>=dev-qt/qttools-6.6:6[linguist]
	>=dev-util/lxqt-build-tools-2.5.0
	virtual/pkgconfig
"
DEPEND="
	>=dev-libs/libqtxdg-4.5.0
	>=dev-qt/qtbase-6.6:6[dbus,gui,widgets]
	>=dev-qt/qtsvg-6.6:6
	kde-frameworks/kwindowsystem:6
	kde-frameworks/kidletime:6
	kde-frameworks/solid:6
	=lxqt-base/liblxqt-${MY_PV}*:=
	=lxqt-base/lxqt-globalkeys-${MY_PV}*
	sys-power/upower
"
# xrandr: it counts the screens with it
RDEPEND="${DEPEND}
	x11-apps/xrandr
"

src_prepare() {
	cmake_src_prepare
	# yoiCore: a laptop closed next to an external screen stays awake, as with elogind.
	sed -i 's/ENABLE_EXT_MON_LIDCLOSED_ACTIONS_KEY, 0)/ENABLE_EXT_MON_LIDCLOSED_ACTIONS_KEY, true)/' \
		config/powermanagementsettings.cpp || die
	grep -q 'LIDCLOSED_ACTIONS_KEY, true)' config/powermanagementsettings.cpp || die
}
