# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DESCRIPTION="Virtual for man"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	|| (
		sys-apps/man-db
		>=app-text/mandoc-1.14.5-r1[system-man]
	)
"
