# Copyright 2022-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

MY_PN="mango"
MY_P=${MY_PN}-${PV}

if [[ ${PV} == *9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/mangowm/mango.git"
else
	SRC_URI="https://github.com/mangowm/mango/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz"
	S="${WORKDIR}/${MY_P}"
	KEYWORDS="amd64"
fi

DESCRIPTION="A fast, feature-rich Wayland compositor built on dwl"
HOMEPAGE="
	https://github.com/mangowm/mango
	https://mangowm.github.io
"

LICENSE="CC0-1.0 GPL-3+ MIT"
SLOT="0"

DOCS=(
	README.md
	.github/CONTRIBUTING.md
)

IUSE="X asan"

RDEPEND="
	>=gui-libs/wlroots-0.20:=[libinput,session,X?]
	<gui-libs/wlroots-0.21:=[X?]
	>=gui-libs/scenefx-0.5:0.5

	dev-libs/cJSON
	dev-libs/glib:2
	dev-libs/libinput:=
	dev-libs/libpcre2
	dev-libs/wayland

	sys-apps/dbus
	x11-misc/dex
	x11-libs/cairo
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-libs/pixman

	X? (
		x11-base/xwayland
		x11-libs/libxcb:=
		x11-libs/xcb-util-wm
	)
"

DEPEND="
	${RDEPEND}
	sys-kernel/linux-headers
"

BDEPEND="
	>=dev-libs/wayland-protocols-1.32
	>=dev-util/wayland-scanner-1.23
	virtual/pkgconfig
"

src_prepare() {
	default
	# yoiCore: OpenRC starts no user D-Bus, so the session brings its own
	sed -i -e 's|^Exec=|Exec=dbus-run-session |' assets/mango.desktop || die
	# yoiCore: without a layout it takes XKB_DEFAULT_LAYOUT, the one of the installer
	sed -i -e '/^xkb_rules_layout=us$/d' assets/config.conf || die
	! grep -q '^xkb_rules_layout' assets/config.conf || die
	# yoiCore: a panel and the programs of /etc/xdg/autostart (sound, network, passwords)
	cat >> assets/config.conf <<-EOF || die

		exec_once=waybar
		exec_once=dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP && dex --autostart --environment mango
		# volume, brightness, media and Print keys
		bindl=NONE,XF86AudioRaiseVolume,spawn,wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
		bindl=NONE,XF86AudioLowerVolume,spawn,wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
		bindl=NONE,XF86AudioMute,spawn,wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
		bindl=NONE,XF86AudioMicMute,spawn,wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
		bindl=NONE,XF86MonBrightnessUp,spawn,brightnessctl set 5%+
		bindl=NONE,XF86MonBrightnessDown,spawn,brightnessctl set 5%-
		bindl=NONE,XF86AudioPlay,spawn,playerctl play-pause
		bindl=NONE,XF86AudioPause,spawn,playerctl play-pause
		bindl=NONE,XF86AudioNext,spawn,playerctl next
		bindl=NONE,XF86AudioPrev,spawn,playerctl previous
		bind=NONE,Print,spawn,grim
	EOF
}

src_configure() {
	local emesonargs=(
		$(meson_feature X xwayland)
		$(meson_use asan)
	)

	meson_src_configure
}
