# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="System information libraries and services of the UKUI desktop"

LICENSE="Apache-2.0 LGPL-2.1 LGPL-3+ MIT"

DEPEND="
	app-arch/libarchive:=
	app-arch/lz4:=
	app-arch/xz-utils
	app-arch/zstd:=
	app-misc/ddcutil:=
	app-text/tesseract:=
	dev-db/sqlite:3
	dev-libs/cJSON
	dev-libs/dbus-glib
	dev-libs/glib:2
	dev-libs/json-c:=
	dev-libs/libnl:3
	dev-libs/libusb:1
	dev-libs/libzip:=
	dev-libs/openssl:=
	dev-qt/qtbase:6[concurrent,dbus,gui,network,widgets]
	dev-qt/qtwebchannel:6
	dev-qt/qtwebsockets:6
	media-gfx/imagemagick:=
	media-libs/alsa-lib
	media-libs/leptonica:=
	media-libs/libexif
	media-libs/opencv:=
	net-libs/libsoup:3.0
	net-misc/curl
	net-misc/networkmanager
	net-print/cups
	net-wireless/bluez:=
	sys-apps/dbus
	sys-apps/file
	sys-apps/hwinfo:=
	sys-apps/kmod:=
	sys-apps/lm-sensors:=
	sys-apps/pciutils
	sys-apps/util-linux
	sys-auth/elogind
	sys-auth/polkit
	sys-block/parted:=
	ukui-base/libkysdk-base
	virtual/libudev:=
	virtual/zlib:=
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXrandr
"
RDEPEND="
	${DEPEND}
	app-admin/logrotate
"
BDEPEND+="
	sys-devel/gettext
"

src_prepare() {
	# Clang refuses a definition that differs from the header
	sed -i 's/^const float kdk_edid_get_gamma/float kdk_edid_get_gamma/' src/hardware/libkyedid.c || die
	ukui_src_prepare
}

src_install() {
	ukui_src_install

	local dir lang
	for dir in "${ED}"/usr/share/locale/*/LC_MESSAGES; do
		lang=${dir%/*} lang=${lang##*/}
		mv "${dir}/${lang}.mo" "${dir}/kysdk-date.mo" || die
		mv "${dir}/kysdk-hardware_${lang}.mo" "${dir}/kysdk-hardware.mo" || die
		mv "${dir}/kysdk-sysinfo_${lang}.mo" "${dir}/kysdk-sysinfo.mo" || die
	done

	# servers that open the session bus to web pages: not started by default
	rm "${ED}"/etc/xdg/autostart/{kysdkHttpServer,kysdk-dbus-websocket}.desktop || die

	ukui_dbus_service com.kylin.kysdk.Net /usr/bin/kysdk-net
	ukui_dbus_service com.kylin.kysdk.service /usr/bin/kySdkDbus
	ukui_dbus_service com.kylin.kysdk.TimeServer /usr/bin/systime
	ukui_dbus_service com.kysdk.base /usr/bin/kysdk-logrotate
}
