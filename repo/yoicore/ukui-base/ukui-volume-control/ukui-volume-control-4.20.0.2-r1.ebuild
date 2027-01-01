# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Sound service and volume control of the UKUI desktop"

LICENSE="Apache-2.0 GPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/libxml2:=
	dev-libs/pugixml
	dev-qt/qtbase:6[dbus,gui,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtsvg:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	media-libs/alsa-lib
	media-libs/libcanberra
	media-libs/libpulse[glib]
	media-libs/libsndfile
	media-video/pipewire:=
	sys-apps/dbus
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-system
	ukui-base/ukui-control-center
	x11-libs/libX11
"
RDEPEND="${DEPEND}"
BDEPEND+="
	dev-cpp/nlohmann_json
"

src_prepare() {
	# installed as they are, without intltool
	sed -i 's/^_//' data/*.desktop || die
	# yoiCore: not in the other desktops
	echo "OnlyShowIn=UKUI;" >> data/ukui-volume-control.desktop || die
	ukui_src_prepare
}
