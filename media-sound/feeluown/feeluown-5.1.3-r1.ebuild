# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A robust, user-friendly and hackable music player"
HOMEPAGE="https://github.com/feeluown/FeelUOwn"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/fluent-runtime-0.4.0[${PYTHON_USEDEP}]
	>=dev-python/pydantic-1.10[${PYTHON_USEDEP}]
	>=media-libs/mutagen-1.37
	dev-python/janus[${PYTHON_USEDEP}]
	dev-python/packaging[${PYTHON_USEDEP}]
	dev-python/pyqt6[gui,opengl,svg,widgets,${PYTHON_USEDEP}]
	dev-python/qasync[${PYTHON_USEDEP}]
	dev-python/requests[${PYTHON_USEDEP}]
	dev-python/tomlkit[${PYTHON_USEDEP}]
	media-video/mpv[libmpv]
"

src_prepare() {
	distutils-r1_src_prepare
	# no examples and tests at the top of site-packages
	sed -i "s/^exclude = \['tests\*'\]/include = ['feeluown*']/" pyproject.toml || die
	# yoiCore: a new user has no ~/.local/share/applications yet
	sed -i -E "s/^( *)write_file\(f_path,/\1f_path.parent.mkdir(parents=True, exist_ok=True)\n&/" \
		feeluown/cli/install.py || die
}
