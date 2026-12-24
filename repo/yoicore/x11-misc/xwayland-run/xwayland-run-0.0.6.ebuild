# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit meson python-single-r1

DESCRIPTION="Small utilities for running Xwayland or Wayland compositors headless"
HOMEPAGE="https://gitlab.freedesktop.org/ofourdan/xwayland-run"
SRC_URI="
	https://gitlab.freedesktop.org/ofourdan/xwayland-run/-/archive/${PV}/xwayland-run-${PV}.tar.bz2
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	${PYTHON_DEPS}
	dev-libs/weston
	x11-apps/xauth
	x11-base/xwayland
"
BDEPEND="
	${PYTHON_DEPS}
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_install() {
	meson_src_install
	python_optimize
	python_fix_shebang "${ED}"/usr/bin
}
