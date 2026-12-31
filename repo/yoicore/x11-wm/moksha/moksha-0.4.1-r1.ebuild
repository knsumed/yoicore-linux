# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools xdg

DESCRIPTION="Desktop of Bodhi Linux, continued from Enlightenment 17"
HOMEPAGE="https://www.bodhilinux.com/moksha-desktop/ https://github.com/JeffHoogland/moksha"
SRC_URI="https://github.com/JeffHoogland/moksha/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"
IUSE="nls"

# Same program and file names as x11-wm/enlightenment.
COMMON_DEPEND="
	>=dev-libs/efl-1.20[X,eet,fontconfig,svg]
	media-libs/alsa-lib
	media-libs/libpulse
	sys-libs/pam
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libxcb:=
	x11-libs/xcb-util-keysyms
"
RDEPEND="${COMMON_DEPEND}
	!x11-wm/enlightenment
	sys-auth/elogind
	x11-misc/xkeyboard-config
"
DEPEND="${COMMON_DEPEND}
	x11-base/xorg-proto
"
BDEPEND="
	sys-devel/gettext
	virtual/pkgconfig
"

PATCHES=( "${FILESDIR}"/${P}-no-pulse-server.patch )

src_prepare() {
	default
	# The detection only knows systemctl, pm-utils and acpid's scripts.
	sed -i \
		-e 's|@HALT@|/usr/bin/loginctl poweroff|' \
		-e 's|@REBOOT@|/usr/bin/loginctl reboot|' \
		-e 's|@SUSPEND@|/usr/bin/loginctl suspend|' \
		-e 's|@HIBERNATE@|/usr/bin/loginctl hibernate|' \
		data/etc/sysactions.conf.in || die
	# autopoint takes the test for the macro as a declaration without a version
	sed -i '/^m4_ifdef(\[AM_GNU_GETTEXT_VERSION\]/,/^\])/{/^AM_GNU/!d}' configure.ac || die
	eautoreconf
}

src_configure() {
	econf \
		--enable-pam \
		--disable-doc \
		$(use_enable nls)
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die

	# A name of its own in the login screen, which x11-misc/xsession-dbus knows.
	mv "${ED}"/usr/share/xsessions/{enlightenment,moksha}.desktop || die
	echo "DesktopNames=Enlightenment" >> "${ED}"/usr/share/xsessions/moksha.desktop || die
}
