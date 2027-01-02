# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DESCRIPTION="LXDE Session default configuration files and nuoveXT2 iconset"
HOMEPAGE="https://wiki.lxde.org/en/LXDE_Common"
SRC_URI="https://downloads.sourceforge.net/lxde/${P}.tar.xz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
IUSE=""

BDEPEND="
	dev-util/intltool
	sys-devel/gettext
	virtual/pkgconfig
"
# lxsession needs this package
PDEPEND="
	lxde-base/lxde-icon-theme
	lxde-base/lxsession
"

src_install() {
	emake DESTDIR="${D}" install
	# The panel counts from the volume it saw last, and may change nothing:
	# left to yoicore-keys (x11-misc/xsession-dbus).
	sed -i '/Volume[A-Za-z]*Key = XF86/d' "${ED}"/etc/xdg/lxpanel/LXDE/panels/panel || die
	# install session file
	insinto /etc/X11/Sessions/
	doins "${FILESDIR}/lxde"
	fperms 755 /etc/X11/Sessions/lxde
	dodoc AUTHORS ChangeLog README
}
