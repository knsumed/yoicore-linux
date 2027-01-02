# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DESCRIPTION="Virtual for SSH client and server"

SLOT="0"
KEYWORDS="amd64"
IUSE="minimal"

RDEPEND="
	minimal? (
		|| ( net-misc/dropbear virtual/openssh )
	)
	!minimal? (
		|| ( virtual/openssh net-misc/dropbear )
	)"
