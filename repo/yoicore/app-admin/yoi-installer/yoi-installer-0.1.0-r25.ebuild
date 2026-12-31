# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1

DESCRIPTION="yoiCore-linux TUI installer (live ISO)"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
# Same source archive as app-admin/yoi (architecture §6.5).
SRC_URI="https://forge.yoicore.invalid/yoicore/yoicore-linux/archive/v${PV}.tar.gz -> yoicore-linux-${PV}.tar.gz"
S="${WORKDIR}/yoicore-linux-${PV}/installer"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
IUSE="btrfs"
RESTRICT="mirror"

# Every program the install steps call (installer/yoi_installer/steps.py).
# The interface uses curses from the Python standard library (no dialog).
RDEPEND="
	app-arch/tar
	app-arch/zstd
	app-crypt/gnupg
	>=app-misc/yoicore-sets-0.1.0-r13
	sys-apps/coreutils
	sys-apps/shadow
	sys-apps/systemd-utils[udev]
	sys-apps/util-linux
	sys-boot/grub
	sys-fs/dosfstools
	sys-fs/e2fsprogs
	btrfs? ( sys-fs/btrfs-progs )
"

# Tests run in the source tree (`make test`); pytest is not packaged.
