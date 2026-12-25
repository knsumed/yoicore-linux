# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A lightweight LLVM Python binding for writing JIT compilers"
HOMEPAGE="http://llvmlite.readthedocs.io"

LICENSE="Apache-2.0 BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	llvm-core/llvm:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-build/cmake
"

src_configure() {
	# only the shared libLLVM is installed
	export LLVMLITE_SHARED=1
	distutils-r1_src_configure
}
