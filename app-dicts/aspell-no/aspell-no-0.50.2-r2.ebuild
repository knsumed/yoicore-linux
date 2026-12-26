# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

ASPELL_LANG="Norwegian"

inherit aspell-dict-r1

LICENSE="GPL-2"
KEYWORDS="amd64"

RDEPEND="!app-dicts/aspell-nb"
