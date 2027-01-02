# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Documentation that simply works"
HOMEPAGE="https://github.com/squidfunk/mkdocs-material"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/babel-2.10[${PYTHON_USEDEP}]
	>=dev-python/colorama-0.4[${PYTHON_USEDEP}]
	>=dev-python/jinja2-3.1.6[${PYTHON_USEDEP}]
	>=dev-python/markdown-3.8.1[${PYTHON_USEDEP}]
	>=dev-python/mkdocs-material-extensions-1.3[${PYTHON_USEDEP}]
	>=dev-python/paginate-0.5[${PYTHON_USEDEP}]
	>=dev-python/pygments-2.20.0[${PYTHON_USEDEP}]
	>=dev-python/pymdown-extensions-11.0.1[${PYTHON_USEDEP}]
	>=dev-python/requests-2.33.0[${PYTHON_USEDEP}]
	>=dev-util/mkdocs-1.6
	dev-python/backrefs[${PYTHON_USEDEP}]
"
BDEPEND="
	>=dev-python/hatch-nodejs-version-0.3.0[${PYTHON_USEDEP}]
	>=dev-python/trove-classifiers-2023.10.18[${PYTHON_USEDEP}]
	dev-python/hatch-requirements-txt[${PYTHON_USEDEP}]
"
