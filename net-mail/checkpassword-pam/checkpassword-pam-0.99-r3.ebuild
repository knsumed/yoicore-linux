# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="checkpassword-compatible authentication program w/pam support"
HOMEPAGE="https://checkpasswd-pam.sourceforge.net/"
SRC_URI="https://downloads.sourceforge.net/checkpasswd-pam/${P}.tar.gz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND=">=sys-libs/pam-0.75"

DOCS=(
	AUTHORS
	NEWS
	README
)

PATCHES=(
	"${FILESDIR}"/${PN}-0.99-clang16-build-fix.patch
)
