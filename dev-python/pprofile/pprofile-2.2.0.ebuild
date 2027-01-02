# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Line-granularity deterministic and statistic Python profiler"
HOMEPAGE="http://github.com/vpelletier/pprofile"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"
