# Copyright 2026 yoiCore-linux contributors
# Copyright 2024-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# yoiCore: the author's GitHub copies; zig checks each one against the hash in its name
declare -g -r -A ZBS_DEPENDENCIES=(
	[pixman-0.3.0-LClMnz2VAAAs7QSCGwLimV5VUYx0JFnX5xWU6HwtMuDX.tar.gz]='https://github.com/ifreund/zig-pixman/archive/refs/tags/v0.3.0.tar.gz'
	[wayland-0.7.0-lQa1kuP8AQD5dW7_o-VKLVD_QbqXe7Zob78r2su7Pyex.tar.gz]='https://github.com/ifreund/zig-wayland/archive/refs/tags/v0.7.0.tar.gz'
	[wlroots-0.20.3-jmOlcsh0BACce9rpfvzUI4V3AalGg9GE0QQkvRFoHo1c.tar.gz]='https://github.com/swaywm/zig-wlroots/archive/refs/tags/v0.20.3.tar.gz'
	[xkbcommon-0.5.0-VDqIe8y3AgDU-cGL02xZplwABH3WbpTimrrgbgTgD_3g.tar.gz]='https://github.com/ifreund/zig-xkbcommon/archive/refs/tags/v0.5.0.tar.gz'
	[translate_c-2.0.2-Q_BUWvBNBwDnyehSiuAJmdFcMYHYGA-Jc3KiYdrV2Dqx.tar.gz]='https://github.com/ziglang/translate-c/archive/cfac21f3199b2b02ce3fd7db652aa456421fe4ab.tar.gz'
	[aro-0.0.0-JSD1QvCRNwC2O1Jkop9TO6sXb1U1vhrH8FnYK1VdEMKn.tar.gz]='https://github.com/Vexu/arocc/archive/630d99ed60fe61ccabe721f1af60881f8b2adde3.tar.gz'
)
ZIG_SLOT="0.17"

inherit zig

DESCRIPTION="Dynamic tiling Wayland compositor: river 0.3 with its own layout program"
HOMEPAGE="https://isaacfreund.com/software/river/ https://github.com/riverwm/river-classic"

SRC_URI="
	https://github.com/riverwm/river-classic/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${ZBS_DEPENDENCIES_SRC_URI}
"
KEYWORDS="amd64"

# river: GPL-3-or-later
# zig-pixman, zig-wayland, zig-wlroots, zig-xkbcommon: MIT
LICENSE="GPL-3+ MIT"
SLOT="0"
IUSE="X +llvm man"

BDEPEND="
	dev-libs/wayland-protocols
	dev-util/wayland-scanner
	man? ( app-text/scdoc )
	|| (
		dev-lang/zig:${ZIG_SLOT}[llvm(+)?]
		dev-lang/zig-bin:${ZIG_SLOT}
	)
"
DEPEND="
	dev-libs/libevdev
	dev-libs/libinput:=
	dev-libs/wayland
	gui-libs/wlroots:0.20[X?]
	x11-libs/libxkbcommon[wayland,X?]
	x11-libs/pixman
"
RDEPEND="
	${DEPEND}
	sys-apps/dbus
	x11-misc/dex
"
# yoiCore: both install /usr/bin/river
RDEPEND+=" !gui-wm/river"

DOCS=( "README.md" )

BUILD_DIR="${S}"

src_prepare() {
	zig_src_prepare
	# yoiCore: OpenRC starts no user D-Bus, so the session brings its own
	sed -i -e 's|^Exec=.*|Exec=dbus-run-session river-session|' contrib/river.desktop || die
	# yoiCore: the example is our default configuration, so give it a launcher
	cat >> example/init <<-EOF || die

		# yoiCore: launcher, panel, and the programs of /etc/xdg/autostart
		# (sound, network, passwords)
		riverctl map normal Super D spawn fuzzel
		riverctl map normal None Print spawn grim
		dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP
		waybar &
		dex --autostart --environment river &
	EOF
}

src_configure() {
	local my_zbs_args=(
		-Dstrip=false # Let Portage control this
		-Dpie=true
		-Dman-pages=$(usex man true false)
		-Dxwayland=$(usex X true false)
		-Dfish-completion=true
		-Dzsh-completion=true
		-Dbash-completion=true
	)

	zig_src_configure
}

src_install() {
	zig_src_install

	insinto /usr/share/wayland-sessions
	doins contrib/river.desktop

	exeinto /usr/share/river-classic
	doexe example/init

	# yoiCore: river without a user configuration has no key bindings at all
	newbin - river-session <<-'EOF'
		#!/bin/sh
		init="${XDG_CONFIG_HOME:-$HOME/.config}/river/init"
		[ -x "$init" ] || init=/usr/share/river-classic/init
		exec river -c "$init"
	EOF
}

pkg_postinst() {
	elog "To change the key bindings, copy ${EROOT}/usr/share/river-classic/init"
	elog "to ~/.config/river/init and edit it."
}
