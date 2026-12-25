# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Print the disk usage of Btrfs subvolumes and snapshots"
HOMEPAGE="https://github.com/nachoparker/btrfs-du"
SRC_URI="https://github.com/nachoparker/btrfs-du/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	sys-fs/btrfs-progs
"

src_install() {
	dobin btrfs-du
	einstalldocs
}
