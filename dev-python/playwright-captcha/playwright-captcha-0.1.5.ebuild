# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{13..14} )

inherit distutils-r1 pypi

DESCRIPTION="Automating captcha solving for Playwright"
HOMEPAGE="https://pypi.org/project/playwright-captcha/"

# License file is different from the license field in `pyproject.toml`
LICENSE="Apache-2.0 MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/2captcha[${PYTHON_USEDEP}]
	dev-python/aiofiles[${PYTHON_USEDEP}]
	dev-python/httpx[${PYTHON_USEDEP}]
	dev-python/playwright[${PYTHON_USEDEP}]
	dev-python/python-dotenv[${PYTHON_USEDEP}]
"
