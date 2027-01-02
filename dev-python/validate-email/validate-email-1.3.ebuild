# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Validate_email verify if an email address is valid and really exists"
HOMEPAGE="http://github.com/syrusakbary/validate_email"

LICENSE="LGPL-3"
SLOT="0"
KEYWORDS="amd64"
