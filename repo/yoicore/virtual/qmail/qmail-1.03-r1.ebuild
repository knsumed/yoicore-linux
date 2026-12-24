# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DESCRIPTION="Virtual for qmail"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="|| (
	mail-mta/netqmail
	mail-mta/notqmail
)"
