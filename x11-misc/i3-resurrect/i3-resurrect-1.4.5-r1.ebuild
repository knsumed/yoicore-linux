# Copyright 2024-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
# yoiCore: our only Python is 3.14
PYTHON_COMPAT=( python3_{13..14} )

PYPI_NO_NORMALIZE=true # Without this - cannot fetch
inherit distutils-r1 pypi

DESCRIPTION="Saving and restoring i3 workspaces"
HOMEPAGE="
	https://github.com/JonnyHaystack/i3-resurrect
	https://pypi.org/project/i3-resurrect
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

# yoiCore: with click and psutil, which it imports
RDEPEND="
	dev-python/click[${PYTHON_USEDEP}]
	dev-python/i3ipc[${PYTHON_USEDEP}]
	dev-python/natsort[${PYTHON_USEDEP}]
	dev-python/psutil[${PYTHON_USEDEP}]
	x11-wm/i3
"

pkg_postins() {
	elog "Documentation: https://github.com/JonnyHaystack/i3-resurrect?tab=readme-ov-file#usage"
	elog "Alternative software: x11-misc/i3-restore"
}
