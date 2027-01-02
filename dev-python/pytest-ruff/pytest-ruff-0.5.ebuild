# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Pytest plugin to check ruff requirements"
HOMEPAGE="https://github.com/businho/pytest-ruff"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/pytest-5[${PYTHON_USEDEP}]
	>=dev-python/ruff-0.0.242[${PYTHON_USEDEP}]
"
BDEPEND="
	dev-python/poetry-dynamic-versioning[${PYTHON_USEDEP}]
"

src_prepare() {
	# the version is already in the sdist
	sed -i -e 's/poetry_dynamic_versioning.backend/poetry.core.masonry.api/' pyproject.toml || die
	distutils-r1_src_prepare
}
