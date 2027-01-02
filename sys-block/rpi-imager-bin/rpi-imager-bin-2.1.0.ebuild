# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop udev xdg

DESCRIPTION="Write operating systems for the Raspberry Pi to SD cards and USB drives"
HOMEPAGE="https://www.raspberrypi.com/software/"
SRC_URI="https://github.com/raspberrypi/rpi-imager/releases/download/v${PV}/imager_${PV}_amd64.AppImage -> ${P}.AppImage"
S="${WORKDIR}/squashfs-root"

LICENSE="Apache-2.0 LGPL-3"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	dev-libs/libinput:=
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libglvnd
	sys-apps/dbus
	sys-apps/util-linux
	sys-auth/polkit
	sys-fs/udisks:2
	sys-libs/mtdev
	virtual/libudev
	x11-libs/libdrm
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-misc/xdg-utils
"

QA_PREBUILT="*"

src_unpack() {
	cp "${DISTDIR}/${P}.AppImage" "${WORKDIR}"/imager || die
	chmod +x "${WORKDIR}"/imager || die
	"${WORKDIR}"/imager --appimage-extract >/dev/null || die
	rm "${WORKDIR}"/imager || die
}

src_install() {
	domenu usr/share/applications/com.raspberrypi.rpi-imager.desktop
	doicon -s scalable usr/share/icons/hicolor/scalable/apps/rpi-imager.svg
	insinto /usr/share/metainfo
	doins usr/share/metainfo/com.raspberrypi.rpi-imager.metainfo.xml
	udev_dorules usr/lib/udev/rules.d/99-rpiboot.rules
	rm -r usr/share usr/lib/udev || die

	# Its own copy of Qt stays beside it
	dodir /opt/rpi-imager
	cp -a AppRun usr "${ED}"/opt/rpi-imager/ || die
	fperms -R go=rX /opt/rpi-imager
	dosym -r /opt/rpi-imager/AppRun /usr/bin/rpi-imager
}

pkg_postinst() {
	xdg_pkg_postinst
	udev_reload
}

pkg_postrm() {
	xdg_pkg_postrm
	udev_reload
}
