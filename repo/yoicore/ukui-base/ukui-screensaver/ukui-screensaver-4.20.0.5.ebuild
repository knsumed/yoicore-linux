# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Screen lock and screensaver of the UKUI desktop"

LICENSE="BSD GPL-2+ GPL-3+ LGPL-2 LGPL-3 MIT"

DEPEND="
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/libpwquality
	dev-libs/openssl:=
	dev-qt/qtbase:6=[dbus,gui,network,sql,sqlite,widgets,X,xml]
	dev-qt/qtmultimedia:6
	dev-qt/qtsvg:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-frameworks/networkmanager-qt:6
	kde-plasma/kwayland:6
	kde-plasma/libkscreen:6=
	media-gfx/qrencode:=
	media-libs/imlib2
	media-libs/libmatemixer
	media-libs/taglib:=
	media-video/ffmpeg:=
	media-video/mpv:=[libmpv]
	net-misc/networkmanager
	sys-auth/elogind
	sys-libs/pam
	ukui-base/kylin-nm-plugin
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-base
	ukui-base/libkysdk-system
	ukui-base/ukui-control-center
	ukui-base/ukui-interface
	x11-libs/libX11
	x11-libs/libXrandr
	x11-libs/libXtst
	x11-libs/libxcb:=
	x11-libs/libxkbcommon
	x11-misc/lightdm
"
RDEPEND="
	${DEPEND}
	media-fonts/noto
"

src_prepare() {
	# used when it happens to be there, for a web page as screensaver
	sed -i '/^find_package(Qt6 COMPONENTS WebEngineCore/d' src/CMakeLists.txt || die
	ukui_src_prepare
}

src_install() {
	ukui_src_install
	# files of ukui-greeter, which is not packaged: UKUI starts from the
	# login manager of the system
	rm -r "${ED}"/usr/share/{lightdm,xgreeters} "${ED}"/usr/bin/start-greeter-session || die
}
