# Copyright 2021-2022 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop toolchain-funcs

DESCRIPTION="A list based tiling window manager in the vein of dwm, bspwm, and xmonad"
HOMEPAGE="https://bitbucket.org/natemaia/dk/src/master/"
SRC_URI="https://bitbucket.org/natemaia/dk/get/bc9bd6349321c27ddb2dd7a9cb7630e2f1794c85.tar.gz -> ${P}.tar.gz"

S="${WORKDIR}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

IUSE="examples man"
RESTRICT=strip

DEPEND="
	x11-base/xcb-proto
	x11-libs/libxcb
	x11-libs/xcb-util-cursor
	x11-libs/xcb-util-keysyms
	x11-libs/xcb-util
	x11-libs/xcb-util-wm
"

RDEPEND="
	${DEPEND}
	x11-misc/sxhkd
	x11-misc/wm-session
"

src_compile() {
	# -Os not happy
	#replace-flags -Os -O2
	cd natemaia-dk-bc9bd6349321 || die
	emake CC="$(tc-getCC)"
}

src_install() {
	cd natemaia-dk-bc9bd6349321 || die
	if use man; then
		sed "s/VERSION/${VERSION}/g" man/dk.1 || die
	    doman man/*.*
	fi

	dobin dk dkcmd
	# yoiCore: without a configuration dk has no keys: its session gives new
	# users the example
	insinto /usr/share/dk
	doins doc/sxhkdrc
	exeinto /usr/share/dk
	doexe doc/dkrc
	newbin - dk-session <<-'EOF'
		#!/bin/sh
		config="${XDG_CONFIG_HOME:-$HOME/.config}/dk"
		[ -d "$config" ] || { mkdir -p "$config" && cp /usr/share/dk/* "$config"; }
		exec wm-session -s tint2 dk dk
	EOF
	make_session_desktop dk dk-session
	dodoc README.md
}

pkg_postinst() {
	elog "The first session copies the keys and settings to ~/.config/dk."
}
