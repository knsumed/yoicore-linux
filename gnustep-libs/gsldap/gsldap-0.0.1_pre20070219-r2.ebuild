# Copyright 1999-2023 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnustep-2

DESCRIPTION="GNUstep LDAP library for openldap C libraries"
HOMEPAGE="https://gnustep.github.io/"
SRC_URI="mirror://gentoo/${P}.tar.gz"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="net-nds/openldap:="
RDEPEND="${DEPEND}"

src_prepare() {
	default
	sed -i -e "s|#include <GNUstepBase/GSCategories.h>||" \
		GSLDAPCom.h || die "GSCategories.h sed failed"
	# the functions of LDAP version 2, hidden by default
	sed -i "1i #define LDAP_DEPRECATED 1" GSLDAPCom.h || die
	# name of the old runtime of GCC
	sed -i "s/object_get_class_name/object_getClassName/g" *.m || die
}
