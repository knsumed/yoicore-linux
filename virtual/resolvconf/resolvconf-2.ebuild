# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual to select between different resolvconf providers"

SLOT="0"
KEYWORDS="amd64"
IUSE="systemd"

RDEPEND="
	systemd? ( >=sys-apps/systemd-239-r1[resolvconf] )
	!systemd? ( net-dns/openresolv )
"
