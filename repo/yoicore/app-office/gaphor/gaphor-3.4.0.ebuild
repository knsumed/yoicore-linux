# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Simple UML and SysML modeling tool"
HOMEPAGE="https://gaphor.org/"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/babel-2.10.3[${PYTHON_USEDEP}]
	>=dev-python/defusedxml-0.7.1[${PYTHON_USEDEP}]
	>=dev-python/dulwich-1.2.21[${PYTHON_USEDEP}]
	>=dev-python/gaphas-5.1[${PYTHON_USEDEP}]
	>=dev-python/generic-1.1.8[${PYTHON_USEDEP}]
	>=dev-python/pillow-13.0.0[${PYTHON_USEDEP}]
	>=dev-python/pycairo-1.29.2[${PYTHON_USEDEP}]
	>=dev-python/pydot-1.4.2[${PYTHON_USEDEP}]
	>=dev-python/tinycss2-1.0.2[${PYTHON_USEDEP}]
	dev-python/jedi[${PYTHON_USEDEP}]
	dev-python/pygobject:3[${PYTHON_USEDEP}]
	gui-libs/gtk:4[introspection]
	gui-libs/gtksourceview:5[introspection]
	gui-libs/libadwaita:1[introspection]
"
