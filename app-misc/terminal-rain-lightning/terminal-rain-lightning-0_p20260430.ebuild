# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="cc3aa19e1e9aec628a608b0ca6b7c475cce98c05"

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Rain and lightning in the terminal"
HOMEPAGE="https://github.com/rmaake1/terminal-rain-lightning"
SRC_URI="https://github.com/rmaake1/terminal-rain-lightning/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/terminal-rain-lightning-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
