# Copyright 2019-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=flit
PYTHON_COMPAT=( python3_{11..14} )

inherit distutils-r1

MY_P=requests_download-${PV}
DESCRIPTION="A convenient function to download to a file using requests"
HOMEPAGE="
	https://github.com/takluyver/requests_download/
	https://pypi.org/project/requests_download/
"
SRC_URI="
	https://github.com/takluyver/requests_download/archive/${PV}.tar.gz
		-> ${MY_P}.gh.tar.gz
"
S=${WORKDIR}/${MY_P}

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/requests[${PYTHON_USEDEP}]
"
BDEPEND="
	${RDEPEND}
"

# there are no tests upstream
RESTRICT="test"

DOCS=( README.rst )

python_prepare_all() {
	# flit_core 4 only reads the standard [project] table.
	cat > pyproject.toml <<-EOF || die
		[build-system]
		requires = ["flit_core"]
		build-backend = "flit_core.buildapi"

		[project]
		name = "requests_download"
		readme = "README.rst"
		dependencies = ["requests"]
		dynamic = ["version", "description"]
	EOF
	distutils-r1_python_prepare_all
}
