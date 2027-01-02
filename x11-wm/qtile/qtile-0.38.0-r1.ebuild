# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=standalone
PYPI_VERIFY_REPO=https://github.com/qtile/qtile
PYTHON_COMPAT=( python3_{14..15} )

inherit distutils-r1 pypi virtualx

DESCRIPTION="A full-featured, hackable tiling window manager written in Python"
HOMEPAGE="
	https://qtile.org/
	https://github.com/qtile/qtile/
	https://pypi.org/project/qtile/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
IUSE="pulseaudio wayland"

DEPEND="
	>=dev-python/cairocffi-1.7.0[${PYTHON_USEDEP}]
	>=dev-python/cffi-1.1.0:=[${PYTHON_USEDEP}]
	wayland? (
		dev-libs/libinput:=
		dev-libs/wayland
		gui-libs/wlroots:0.20
	)
"
RDEPEND="
	${DEPEND}
	dev-python/dbus-fast[${PYTHON_USEDEP}]
	dev-python/pygobject[${PYTHON_USEDEP}]
	>=dev-python/xcffib-1.14.0[${PYTHON_USEDEP}]
	x11-libs/cairo[X,xcb(+)]
	x11-libs/libnotify[introspection]
	x11-libs/pango
	x11-misc/dex
	pulseaudio? (
		dev-python/pulsectl-asyncio[${PYTHON_USEDEP}]
		media-libs/libpulse
	)
"
DEPEND+="
	wayland? (
		dev-libs/wayland-protocols
	)
"
BDEPEND="
	dev-python/setuptools[${PYTHON_USEDEP}]
	dev-python/setuptools-scm[${PYTHON_USEDEP}]
	test? (
		dev-python/isort[${PYTHON_USEDEP}]
		dev-python/libcst[${PYTHON_USEDEP}]
		media-gfx/imagemagick[X]
		x11-base/xorg-server[xephyr,xvfb]
		x11-terms/xterm
	)
	wayland? (
		dev-util/wayland-scanner
	)
"

EPYTEST_PLUGINS=( anyio pytest-{asyncio,httpbin,timeout} )
EPYTEST_RERUNS=5
: ${EPYTEST_TIMEOUT:=180}
distutils_enable_tests pytest

python_prepare_all() {
	distutils-r1_python_prepare_all

	mkdir bin || die

	# yoiCore: the X11 session is started by our script (sound, tray programs);
	# the Wayland one needs a bus, and starts them from the default configuration.
	sed -i -e 's|^Exec=.*|Exec=/etc/X11/Sessions/qtile|' \
		-e '$aDesktopNames=qtile' resources/qtile.desktop || die
	sed -i -e 's|^Exec=|Exec=dbus-run-session |' \
		-e '$aDesktopNames=qtile' resources/qtile-wayland.desktop || die
	sed -i -e '/^from libqtile import /s/bar, /bar, hook, /' \
		libqtile/resources/default_config.py || die
	grep -q "import bar, hook, " libqtile/resources/default_config.py || die
	cat "${FILESDIR}"/autostart.py >> libqtile/resources/default_config.py || die
}

src_compile() {
	local -x CFFI_TMPDIR=${T}
	local DISTUTILS_CONFIG_SETTINGS_JSON="{\"backend\": \"$(usex wayland wayland x11)\"}"
	distutils-r1_src_compile
}

src_test() {
	virtx distutils-r1_src_test
}

python_test() {
	local EPYTEST_DESELECT=(
		# mypy stuff
		test/test_check.py
		test/migrate/test_check_migrations.py

		# TODO
		'test/backend/wayland/test_idle_inhibit.py::test_inhibitor_open[1-x11-InhibitorConfig]'
		'test/backend/wayland/test_idle_inhibit.py::test_inhibitor_visible[1-x11-InhibitorConfig]'
		'test/backend/wayland/test_idle_inhibit.py::test_inhibitor_focus[1-x11-InhibitorConfig]'
		'test/backend/wayland/test_idle_inhibit.py::test_inhibitor_fullscreen[1-x11-InhibitorConfig]'
		'test/backend/wayland/test_idle_inhibit.py::test_inhibitor_global[1-x11-InhibitorConfig]'
		test/shell_scripts/test_repl_server.py::test_repl_server_executes_code
	)

	cd "${BUILD_DIR}/install$(python_get_sitedir)" || die
	cp -R "${S}/test" . || die

	local -x TZ=UTC
	nonfatal epytest --backend=x11 $(usev wayland '--backend=wayland')
	local ret=${?}
	rm -rf test || die

	[[ ${ret} -eq 0 ]] || die -n "Tests failed with ${EPYTHON}"
}

python_install_all() {
	local DOCS=( CHANGELOG README.rst )
	distutils-r1_python_install_all

	insinto /usr/share/xsessions
	doins resources/qtile.desktop

	insinto /usr/share/wayland-sessions
	doins resources/qtile-wayland.desktop

	exeinto /etc/X11/Sessions
	newexe "${FILESDIR}"/${PN}-session-r1 ${PN}
}
