# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit autotools python-single-r1 xdg

MY_P="NsCDE-${PV}"
DESCRIPTION="Desktop with the look of CDE, on the FVWM window manager"
HOMEPAGE="https://github.com/NsCDE/NsCDE"
SRC_URI="https://github.com/NsCDE/NsCDE/releases/download/${PV}/${MY_P}.tar.gz"
S="${WORKDIR}/${MY_P}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

COMMON_DEPEND="
	${PYTHON_DEPS}
	app-shells/ksh
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXpm
"
# File-MimeInfo gives mimeopen, sys-devel/gcc the cpp that xrdb runs.
RDEPEND="${COMMON_DEPEND}
	$(python_gen_cond_dep '
		dev-python/psutil[${PYTHON_USEDEP}]
		dev-python/pyqt6[gui,${PYTHON_USEDEP}]
		dev-python/pyxdg[${PYTHON_USEDEP}]
		dev-python/pyyaml[${PYTHON_USEDEP}]
	')
	dev-perl/File-MimeInfo
	media-fonts/dejavu
	media-gfx/imagemagick[X,png]
	sys-devel/gettext
	x11-apps/xdpyinfo
	x11-apps/xprop
	x11-apps/xrandr
	x11-apps/xrdb
	x11-apps/xrefresh
	x11-apps/xset
	x11-misc/dunst
	x11-misc/rofi
	x11-misc/stalonetray
	x11-misc/xclip
	x11-misc/xdotool
	x11-misc/xscreensaver
	x11-misc/xsession-dbus
	x11-misc/xsettingsd
	x11-terms/xterm
	x11-wm/fvwm3
"
DEPEND="${COMMON_DEPEND}
	x11-base/xorg-proto
"
BDEPEND="${PYTHON_DEPS}
	app-shells/ksh
	sys-devel/gettext
"

src_prepare() {
	default

	# Written for Qt 5; the few calls it makes are in Qt 6 too.
	sed -i -e 's/from PyQt5 import/from PyQt6 import/' \
		-e 's/Qt\.MaskOutColor/Qt.MaskMode.MaskOutColor/' \
		lib/python/ThemeGtk.py.in nscde_tools/themegen.in || die

	# x11-misc/xsession-dbus has started the autostart programs already.
	sed -i '/Exec exec dex/d' data/fvwm/Init.fvwmconf || die

	eautoreconf
}

src_configure() {
	econf \
		--with-python-shebang="${PYTHON}" \
		--with-xsessiondir="${EPREFIX}"/usr/share/xsessions
}

src_install() {
	emake DESTDIR="${D}" docdir="${EPREFIX}"/usr/share/doc/${PF} install
	python_optimize "${ED}"/usr/$(get_libdir)/NsCDE/python
}
