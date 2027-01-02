# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Packet creation and parsing with definitions for the TCP/IP protocols"
HOMEPAGE="https://github.com/kbandla/dpkt"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"
