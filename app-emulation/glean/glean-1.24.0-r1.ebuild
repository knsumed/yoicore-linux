# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )
DISTUTILS_USE_PEP517=setuptools

inherit edo distutils-r1 pypi udev

DESCRIPTION="Simple program to write static config from config-drive"
HOMEPAGE="https://opendev.org/opendev/glean"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="dev-python/pbr[${PYTHON_USEDEP}]"
BDEPEND="${RDEPEND}
	test? (
		>=dev-python/oslotest-1.1.0[${PYTHON_USEDEP}]
		>=dev-python/testscenarios-0.5.0[${PYTHON_USEDEP}]
		>=dev-python/testtools-2.3.0[${PYTHON_USEDEP}]
	)
"

PATCHES=(
	"${FILESDIR}"/${PN}-1.24.0-support-gentoo-install.patch
)

distutils_enable_tests unittest

python_prepare_all() {
	# the script runs as __main__, which is no package
	sed -i "s/ires.files(__name__)/ires.files('glean')/" glean/install.py || die
	# install the OpenRC service, but leave it to the user to add it to a runlevel
	sed -i -e "s|os.path.exists('/etc/gentoo-release')|True|" \
		-e "s|subprocess.call(\['rc-update'.*|pass|" glean/install.py || die
	distutils-r1_python_prepare_all
}

python_install_all() {
	distutils-r1_python_install_all
	edo "${EPYTHON}" -m glean.install
}

pkg_postinst() {
	udev_reload
}

pkg_postrm() {
	udev_reload
}
