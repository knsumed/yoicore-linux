# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Active Directory information dumper via LDAP"
HOMEPAGE="https://github.com/dirkjanm/ldapdomaindump/"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/ldap3-2.5[${PYTHON_USEDEP}]
	dev-python/dnspython[${PYTHON_USEDEP}]
"

src_prepare() {
	# pyproject.toml has entry points with the same names
	sed -i -e '/scripts=/d' setup.py || die
	distutils-r1_src_prepare
}
