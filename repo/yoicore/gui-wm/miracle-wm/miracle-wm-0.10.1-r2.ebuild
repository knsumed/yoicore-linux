# Copyright 2024-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{13..14} )

inherit cmake python-single-r1

DESCRIPTION="Tiling Wayland compositor based on Mir"
HOMEPAGE="https://github.com/miracle-wm-org/miracle-wm"
SRC_URI="https://github.com/miracle-wm-org/miracle-wm/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-3+ MIT"
SLOT="0"
KEYWORDS="amd64"
IUSE="systemd test +tools"
REQUIRED_USE="systemd? ( ${PYTHON_REQUIRED_USE} )"
RESTRICT="!test? ( test )"

COMMON_DEPEND="
	dev-cpp/yaml-cpp:=
	dev-cpp/nlohmann_json
	dev-libs/glib:2
	dev-libs/json-c:=
	dev-libs/libevdev
	dev-libs/libpcre2:=
	dev-libs/wayland
	>=gui-libs/mir-2.18:=
	media-libs/libglvnd
	x11-base/xwayland
	x11-libs/libxkbcommon
	tools? (
		gui-libs/gtk:4
		gui-libs/gtk4-layer-shell
		x11-libs/cairo
	)
"
RDEPEND="
	${COMMON_DEPEND}
	gui-apps/fuzzel
	gui-apps/waybar
	gui-terms/foot
	sys-apps/dbus
	x11-misc/dex
	systemd? (
		${PYTHON_DEPS}
		$(python_gen_cond_dep '
			dev-python/dbus-next[${PYTHON_USEDEP}]
			dev-python/tenacity[${PYTHON_USEDEP}]
		')
	)
"
DEPEND="
	${COMMON_DEPEND}
	media-libs/glm
"
BDEPEND="
	virtual/pkgconfig
	test? ( dev-cpp/gtest )
"

PATCHES=(
	"${FILESDIR}/${PN}-0.10.1-disable-mirtest.patch"
	"${FILESDIR}/${PN}-0.10.1-no-automagic.patch"
	"${FILESDIR}/${PN}-0.10.1-add-missing-headers.patch"
)

pkg_setup() {
	use systemd && python-single-r1_pkg_setup
}

src_prepare() {
	cmake_src_prepare
	# yoiCore: OpenRC starts no user D-Bus, so the session brings its own
	sed -i -e 's|^Exec=|Exec=dbus-run-session |' \
		session/usr/share/wayland-sessions/miracle-wm.desktop.in || die
	# yoiCore: miracle-wm has no panel or launcher by itself: its session gives new
	# users a configuration with them
	cat > src/miracle-wm-session.none.in <<-'EOF' || die
		#!/bin/sh
		config="${XDG_CONFIG_HOME:-$HOME/.config}/miracle-wm"
		[ -e "$config/config.yaml" ] || {
			mkdir -p "$config" && cp /usr/share/miracle-wm/config.yaml "$config"
		}
		exec @CMAKE_INSTALL_FULL_BINDIR@/miracle-wm
	EOF
	use test || cmake_comment_add_subdirectory tests/
	use systemd && python_fix_shebang session/usr/bin/libexec/miracle-wm-wait-sni-ready
}

src_configure() {
	local mycmakeargs=(
		-DSYSTEMD_INTEGRATION=$(usex systemd)
		-DENABLE_TESTS=$(usex test)
		# depends on wasmedge, which is not available as a package
		-DFEATURE_PLUGIN_SYSTEM=OFF
		-DBUILD_ERROR_REPORTER=$(usex tools)
		-DBUILD_DEBUG_OVERLAY=$(usex tools)
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install
	insinto /usr/share/miracle-wm
	newins - config.yaml <<-EOF
		terminal: foot
		custom_actions: # Super+D: menu of the programs
		  - command: fuzzel
		    action: down
		    modifiers:
		      - primary
		    key: d
		  - {command: wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+, action: down, modifiers: [], key: XF86AudioRaiseVolume}
		  - {command: wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-, action: down, modifiers: [], key: XF86AudioLowerVolume}
		  - {command: wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle, action: down, modifiers: [], key: XF86AudioMute}
		  - {command: wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle, action: down, modifiers: [], key: XF86AudioMicMute}
		  - {command: brightnessctl set 5%+, action: down, modifiers: [], key: XF86MonBrightnessUp}
		  - {command: brightnessctl set 5%-, action: down, modifiers: [], key: XF86MonBrightnessDown}
		  - {command: playerctl play-pause, action: down, modifiers: [], key: XF86AudioPlay}
		  - {command: playerctl play-pause, action: down, modifiers: [], key: XF86AudioPause}
		  - {command: playerctl next, action: down, modifiers: [], key: XF86AudioNext}
		  - {command: playerctl previous, action: down, modifiers: [], key: XF86AudioPrev}
		  - {command: grim, action: down, modifiers: [], key: Print}
		startup_apps:
		  - command: waybar
		    restart_on_death: true
		  - command: sh -c 'dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP; exec dex --autostart --environment miracle-wm'
	EOF
}

src_test() {
	"${BUILD_DIR}/tests/miracle-wm-tests" || die
	"${BUILD_DIR}/miracle-wm-c/test_miracle_wm_c_api" || die
}
