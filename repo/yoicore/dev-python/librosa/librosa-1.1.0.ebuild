# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python library for music and audio analysis"
HOMEPAGE="https://librosa.org"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/decorator-5.2.1[${PYTHON_USEDEP}]
	>=dev-python/joblib-1.5.0[${PYTHON_USEDEP}]
	>=dev-python/lazy-loader-0.5[${PYTHON_USEDEP}]
	>=dev-python/msgpack-1.1.1[${PYTHON_USEDEP}]
	>=dev-python/numba-0.61.0[${PYTHON_USEDEP}]
	>=dev-python/numpy-2.3.0[${PYTHON_USEDEP}]
	>=dev-python/pooch-1.9.0[${PYTHON_USEDEP}]
	>=dev-python/scikit-learn-1.7.0[${PYTHON_USEDEP}]
	>=dev-python/scipy-1.15.0[${PYTHON_USEDEP}]
	>=dev-python/soundfile-0.13.0[${PYTHON_USEDEP}]
	>=dev-python/soxr-1.0.0[${PYTHON_USEDEP}]
"
