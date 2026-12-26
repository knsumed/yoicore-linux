# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Create a bootable USB stick from a Windows image"
HOMEPAGE="https://github.com/WoeUSB/WoeUSB"
SRC_URI="https://github.com/WoeUSB/WoeUSB/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/WoeUSB-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-arch/wimlib
	app-shells/bash
	net-misc/wget
	sys-block/parted
	sys-boot/grub:2[grub_platforms_pc]
	sys-fs/dosfstools
	sys-fs/ntfs3g[ntfsprogs]
"

src_prepare() {
	default
	sed -i -e "s/@@WOEUSB_VERSION@@/${PV}/" sbin/woeusb share/man/man1/woeusb.1 || die
}

src_install() {
	dosbin sbin/woeusb
	doman share/man/man1/woeusb.1
	einstalldocs
}
