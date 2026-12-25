# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Context manager to raise an exception when a future is done"
HOMEPAGE="https://github.com/bluetooth-devices/async_interrupt"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"
