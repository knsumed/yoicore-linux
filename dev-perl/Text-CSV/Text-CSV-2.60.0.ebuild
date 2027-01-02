# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=ISHIGAKI
DIST_VERSION=2.06
inherit perl-module

DESCRIPTION="Manipulate comma-separated value strings"

SLOT="0"
KEYWORDS="amd64"
IUSE="+xs"

RDEPEND="
	xs? ( >=dev-perl/Text-CSV_XS-1.590.0 )
"

src_test() {
	perl_rm_files t/00_pod.t
	perl-module_src_test
}
