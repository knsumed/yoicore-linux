# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual for the pkg-config implementation"
SLOT="0"
KEYWORDS="amd64"
IUSE="+native-symlinks"

RDEPEND="dev-util/pkgconf[native-symlinks(+)=]"
