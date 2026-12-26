# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop toolchain-funcs

DESCRIPTION="Small floating window manager for X11, driven by a command-line client"
HOMEPAGE="https://berrywm.org https://github.com/JLErvin/berry"
SRC_URI="https://github.com/JLErvin/berry/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/fontconfig
	x11-libs/libX11
	x11-libs/libXft
	x11-libs/libXinerama
"
RDEPEND="
	${DEPEND}
	x11-misc/sxhkd
	x11-misc/wm-session
"
BDEPEND="virtual/pkgconfig"

DOCS=( README.md )

src_prepare() {
	default
	# our flags, and no stripping by the Makefile
	sed -i \
		-e '/^INSTALL_PROGRAM/s/ -s$//' \
		-e 's/-Os -g0 //' \
		-e 's/:= -s$/:=/' \
		-e 's/^CFLAGS\t\t:=/CFLAGS\t\t+=/' \
		Config.mk.in || die
}

src_configure() {
	tc-export CC
	./configure --prefix="${EPREFIX}/usr" --mandir="${EPREFIX}/usr/share/man" || die
}

src_install() {
	default

	# yoiCore: upstream ships no session file, and without a configuration
	# berry has no keys: its session gives new users the example
	sed -i -e 's/{+10,-10}/{+10%,10%-}/' -e 's/xbacklight/brightnessctl set/' examples/sxhkdrc || die
	echo 'sxhkd -c "${XDG_CONFIG_HOME:-$HOME/.config}/berry/sxhkdrc" &' >> examples/autostart || die
	insinto /usr/share/berry
	doins examples/sxhkdrc
	exeinto /usr/share/berry
	doexe examples/autostart
	newbin - berry-session <<-'EOF'
		#!/bin/sh
		config="${XDG_CONFIG_HOME:-$HOME/.config}/berry"
		[ -d "$config" ] || { mkdir -p "$config" && cp /usr/share/berry/* "$config"; }
		exec wm-session -s tint2 berry berry
	EOF
	make_session_desktop berry berry-session
}

pkg_postinst() {
	elog "The first session copies the keys and settings to ~/.config/berry."
}
