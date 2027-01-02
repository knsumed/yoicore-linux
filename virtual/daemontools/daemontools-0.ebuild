# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DESCRIPTION="Virtual for daemontools"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="|| (
	sys-process/daemontools
	sys-process/daemontools-encore
)"
