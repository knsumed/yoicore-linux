# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1

DESCRIPTION="yoiCore-linux compiles packages for yoi install --source"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
# The source archive is produced by `make dist` (reproducible; `make manifest`
# updates the Manifest) and placed in DISTDIR by the
# build pipeline; the host name is a placeholder until the self-hosted forge
# is online (architecture §6.5).
SRC_URI="https://forge.yoicore.invalid/yoicore/yoicore-linux/archive/v${PV}.tar.gz -> yoicore-linux-${PV}.tar.gz"
S="${WORKDIR}/yoicore-linux-${PV}/yoi"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror"

# yoi 0.1 was this package: the same files.
RDEPEND="
	!<app-admin/yoi-0.2
	sys-apps/portage[${PYTHON_USEDEP}]
	app-portage/gentoolkit
	app-portage/portage-utils
"

# Tests run in the source tree (`make test`); pytest is not packaged.
