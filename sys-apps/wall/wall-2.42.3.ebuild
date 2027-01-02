# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Write a message to the terminals of all users (from util-linux)"
HOMEPAGE="https://github.com/util-linux/util-linux"
SRC_URI="https://www.kernel.org/pub/linux/utils/util-linux/v$(ver_cut 1-2)/util-linux-${PV}.tar.xz"
S="${WORKDIR}/util-linux-${PV}"

LICENSE="GPL-2+ BSD LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

# sys-apps/util-linux of the base system is built without it, as wall is
# setgid tty there.  Here it is not: it reaches all terminals when root runs it.
RDEPEND="!sys-apps/util-linux[tty-helpers]"
BDEPEND="virtual/pkgconfig"

src_configure() {
	tc-export CC
	econf \
		--disable-all-programs \
		--enable-wall \
		--disable-makeinstall-chown \
		--disable-makeinstall-setuid \
		--disable-nls \
		--without-systemd
}

src_install() {
	# only wall: the build also has files that sys-apps/util-linux installs
	dobin wall
	doman term-utils/wall.1
	einstalldocs
}
