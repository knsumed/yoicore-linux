# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit cmake optfeature python-any-r1

DESCRIPTION="Dynamic tiling Wayland compositor with animations"
HOMEPAGE="https://hypr.land/ https://github.com/hyprwm/Hyprland"
SRC_URI="https://github.com/hyprwm/Hyprland/releases/download/v${PV}/source-v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/hyprland-source"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"
# The tests start the compositor.
RESTRICT="test"

RDEPEND="
	>=dev-libs/hyprgraphics-0.9.0:=
	>=dev-libs/hyprlang-0.6.8:=
	>=gui-libs/aquamarine-0.16.0:=
	>=gui-libs/hyprcursor-0.1.14:=
	>=gui-libs/hyprwire-0.3.1:=
	>=gui-libs/hyprutils-0.14.5:=
	dev-cpp/muParser:=
	dev-libs/glib:2
	dev-libs/libei
	dev-libs/libinput:=
	dev-libs/re2:=
	dev-libs/udis86
	dev-libs/wayland
	dev-util/glslang:=
	media-libs/lcms:2
	media-libs/libcanberra
	media-libs/libglvnd
	media-libs/mesa
	sys-apps/util-linux
	x11-base/xwayland
	x11-misc/dex
	x11-libs/cairo
	x11-libs/libdrm
	x11-libs/libxcb:=
	x11-libs/libXcursor
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-libs/pixman
	x11-libs/xcb-util-errors
	x11-libs/xcb-util-wm
"
DEPEND="
	${RDEPEND}
	>=dev-cpp/glaze-6
	>=dev-lang/lua55-5.5.1
	>=dev-libs/hyprland-protocols-0.8.0
	>=dev-libs/wayland-protocols-1.49
"
BDEPEND="
	${PYTHON_DEPS}
	>=dev-util/hyprwayland-scanner-0.4.6
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_prepare() {
	# yoiCore: OpenRC; elogind gives the session, this gives it a D-Bus.
	sed -i -e 's|^Exec=|Exec=dbus-run-session |' example/hyprland.desktop.in || die
	# yoiCore: the default configuration, copied to the user's home at the first
	# start, names programs we do not install with it and starts nothing: name those
	# of @yoicore-desktop-hyprland, start the bar and the programs of
	# /etc/xdg/autostart (sound, network, passwords), and lock the screen.
	sed -i -e 's|"dolphin"|"thunar"|' -e 's|"hyprlauncher"|"fuzzel"|' example/hyprland.lua || die
	# yoiCore: an empty layout means XKB_DEFAULT_LAYOUT, the one of the installer
	sed -i -e 's|kb_layout  = "us"|kb_layout  = ""|' example/hyprland.lua || die
	grep -q 'kb_layout  = ""' example/hyprland.lua || die
	cat >> example/hyprland.lua <<-'EOF' || die

		-- yoiCore: programs started with the session
		hl.on("hyprland.start", function ()
		    hl.exec_cmd("waybar")
		    hl.exec_cmd("hypridle")
		    hl.exec_cmd("dex --autostart --environment Hyprland")
		end)

		-- yoiCore: lock the screen
		hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))

		-- yoiCore: Print: choose a part of the screen with the mouse, then paste it anywhere
		hl.bind("Print", hl.dsp.exec_cmd([[area=$(slurp) && grim -g "$area" - | wl-copy]]))
	EOF
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DNO_SYSTEMD=ON
		-DNO_UWSM=ON
		# hyprpm compiles plugins on the user's machine; yoiCore is binary.
		-DNO_HYPRPM=ON
	)
	cmake_src_configure
}

pkg_postinst() {
	optfeature "screen lock" "gui-apps/hypridle gui-apps/hyprlock"
	optfeature "screen sharing" gui-libs/xdg-desktop-portal-hyprland
	optfeature "dialogs of Hyprland" gui-apps/hyprland-guiutils
	optfeature "the terminal of the default configuration" x11-terms/kitty
}
