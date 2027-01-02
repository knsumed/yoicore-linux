# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Settings of the UKUI desktop"

LICENSE="BSD GPL-2 GPL-3+ LGPL-2.1+ MIT"

DEPEND="
	app-misc/ddcutil:=
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/libpwquality
	dev-libs/libxml2:=
	dev-qt/qtbase:6[concurrent,cups,dbus,gui,network,sql,sqlite,widgets,xml]
	dev-qt/qtdeclarative:6
	dev-qt/qtsvg:6
	gnome-base/dconf
	kde-frameworks/kconfig:6
	kde-frameworks/kconfigwidgets:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kglobalaccel:6
	kde-frameworks/ki18n:6
	kde-frameworks/kservice:6
	kde-frameworks/kwidgetsaddons:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-frameworks/kxmlgui:6
	kde-plasma/libkscreen:6=
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libpulse
	net-print/cups
	sys-auth/polkit-qt
	sys-libs/pam
	sys-power/upower:=
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-base
	ukui-base/libkysdk-system
	ukui-base/ukui-interface
	ukui-base/ukui-quick
	ukui-base/ukui-service-manager
	virtual/libcrypt:=
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libxkbfile
	x11-libs/libxklavier
"
RDEPEND="
	${DEPEND}
	sys-apps/accountsservice
"
BDEPEND+="
	dev-libs/boost
	x11-base/xorg-proto
"

src_prepare() {
	# the older copy of libkylin-chkname in the tree is GPL; the library itself
	# is under a licence that is not in @FREE.  Its list of reserved names is
	# not needed: AccountsService refuses a name that exists.
	sed -i -e 's/ -lkylin_chkname//' -e 's/^    createusernew\.cpp/    kylin-chkname.cpp &/' \
		plugins/account/userinfo/userinfo.pro || die
	sed -i -e 's:<kylin-chkname\.h>:"kylin-chkname.h":' -e 's/toLatin1()\.data(), 1);/toLatin1().data(), 0);/' \
		plugins/account/userinfo/createusernew.cpp || die
	sed -i 's/strnlen(name, sizeof(name))/strlen(name)/g' plugins/account/userinfo/kylin-chkname.cpp || die
	# FcFreeTypeQuery has a header of its own
	sed -i '/fontconfig\/fontconfig\.h/a #include <fontconfig/fcfreetype.h>' \
		plugins/personalized/fonts/fonts.cpp registeredSession/plugins/font/libfun.cpp || die
	ukui_src_prepare
}

pkg_postinst() {
	ukui_pkg_postinst
	# upstream wants it setuid root, with both passwords on its command line
	elog "The settings cannot change the password of the user: run passwd instead."
}
