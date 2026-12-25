# Copyright 2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=flit
# yoiCore: our only Python is 3.14
PYTHON_COMPAT=( python3_{13..14} )

inherit distutils-r1 pypi

DESCRIPTION="Implements the hashids algorithm in python"
HOMEPAGE="
	https://hashids.org/python/
	https://pypi.org/project/hashids/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_prepare() {
	# flit_core 4 reads the metadata from [project] only
	sed -e 's/^\[tool\.flit\.metadata\]$/[project]\nname = "hashids"\ndynamic = ["version", "description"]/' \
		-e '/^module\|^author/d' \
		-e 's/^home-page = \(.*\)/urls = { Homepage = \1 }/' \
		-e 's/^description-file *=/readme =/' \
		-e 's/^\[tool\.flit\.metadata\.requires-extra\]/[project.optional-dependencies]/' \
		-i pyproject.toml || die

	distutils-r1_src_prepare
}

distutils_enable_tests pytest
