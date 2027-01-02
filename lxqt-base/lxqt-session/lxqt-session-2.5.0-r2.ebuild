# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

MY_PV="$(ver_cut 1-2)"

DESCRIPTION="LXQt Session Manager"
HOMEPAGE="
	https://lxqt-project.org/
	https://github.com/lxqt/lxqt-session/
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
IUSE="+udev"

BDEPEND="
	>=dev-qt/qttools-6.6:6[linguist]
	>=dev-util/lxqt-build-tools-2.5.0
"
DEPEND="
	>=app-misc/qtxdg-tools-4.5.0
	>=dev-libs/libqtxdg-4.5.0
	>=dev-qt/qtbase-6.6:6[dbus,gui,widgets]
	kde-frameworks/kwindowsystem:6[X]
	kde-plasma/layer-shell-qt:6
	=lxqt-base/liblxqt-${MY_PV}*:=
	sys-process/procps:=
	x11-libs/libX11
	x11-misc/xdg-user-dirs
	udev? ( virtual/libudev:= )
"
RDEPEND="${DEPEND}"

src_prepare() {
	cmake_src_prepare
	# yoiCore: with KWin installed too, the first login asked which to take.
	find . -name session.conf -exec sed -i '/^\[General\]/a window_manager=openbox' {} + || die
	grep -rq '^window_manager=openbox' --include=session.conf . || die
	# yoiCore: no locker on Wayland: nothing before sleep, nothing in the menu.
	# LXQt does not see that the screen is locked already, hence pgrep.
	find . -name session.conf -exec sed -i '/^\[General\]/a lock_command_wayland="sh -c \\"pgrep -xu $(id -u) swaylock || exec swaylock -f -c 000000\\""' {} + || die
	grep -rq '^lock_command_wayland=' --include=session.conf . || die
}

src_configure() {
	local mycmakeargs=(
		-DWITH_LIBUDEV=$(usex udev)
	)

	cmake_src_configure
}

src_install() {
	cmake_src_install
	doman lxqt-config-session/man/*.1 lxqt-session/man/*.1

	newenvd - 91lxqt-config-dir <<- _EOF_
		XDG_CONFIG_DIRS='${EPREFIX}/usr/share'
	_EOF_
}
