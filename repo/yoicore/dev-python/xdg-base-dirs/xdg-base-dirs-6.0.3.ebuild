# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=uv-build
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python module for accessing XDG base directory paths"
HOMEPAGE="https://github.com/srstevenson/xdg-base-dirs"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"
