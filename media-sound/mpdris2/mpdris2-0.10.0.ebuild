# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit autotools python-single-r1

DESCRIPTION="MPRIS 2 interface for the Music Player Daemon"
HOMEPAGE="https://github.com/eonpatapon/mpDris2"
SRC_URI="
	https://github.com/eonpatapon/mpDris2/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/mpDris2-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	$(python_gen_cond_dep '
		dev-python/dbus-python[${PYTHON_USEDEP}]
		dev-python/pygobject:3[${PYTHON_USEDEP}]
		dev-python/python-mpd2[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
	x11-libs/libnotify[introspection]
"
BDEPEND="
	${PYTHON_DEPS}
	dev-util/intltool
	sys-devel/gettext
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_prepare() {
	default
	eautoreconf
}

src_install() {
	default
	python_doscript src/mpDris2
	# started by D-Bus or by the desktop's autostart
	rm -r "${ED}"/usr/lib/systemd || die
}
