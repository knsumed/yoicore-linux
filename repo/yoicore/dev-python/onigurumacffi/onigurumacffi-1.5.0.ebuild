# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python cffi bindings for the oniguruma regex engine"
HOMEPAGE="https://github.com/asottile/onigurumacffi"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/oniguruma:=
"
RDEPEND="
	${DEPEND}
	>=dev-python/cffi-1[${PYTHON_USEDEP}]
"
