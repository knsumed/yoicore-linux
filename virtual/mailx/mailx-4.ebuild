# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual for mail implementations"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="|| (
	net-mail/mailutils[clients]
	mail-client/mailx
	mail-client/s-nail
	)"
