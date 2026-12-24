# Copyright 2026 yoiCore-linux contributors
# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="A lightweight TUI (ncurses-like) display manager for Linux and BSD"
HOMEPAGE="https://github.com/fairyglade/ly"

# yoiCore: GitHub copies; zig checks each one against the hash in its name
declare -g -r -A ZBS_DEPENDENCIES=(
	[aro-0.0.0-JSD1QtuBNwCASyBtNF3pqTl_W3oAJQGEVyFAtrBSE_Pa.tar.gz]='https://github.com/Vexu/arocc/archive/d0c8c4d9c55daa7ef6e40cf0f630a5b5e900989b.tar.gz'
	[clap-0.12.0-oBajB4XpAQCF1WRKnD5KOKPsnwwT_NNdAJ7Ww3irYJac.tar.gz]='https://github.com/Hejsil/zig-clap/archive/05faf3905e8548f5cc269a8836e154065e70128d.tar.gz'
	[ini-0.1.0-YCQ9YnsrAAAxl1kQHi95ths2vSkdPIJxzUg6e2Oo83w_.tar.gz]='https://github.com/ziglibs/ini/archive/10cfba648f709588ab2f8785f56641024c510df9.tar.gz'
	[translate_c-0.0.0-Q_BUWoROBwAyokT5SJSw4YIrwdLd1w53i-pEYwBDqXZt.tar.gz]='https://github.com/ziglang/translate-c/archive/38d8339d9050eafe5dcf85b4fc9368576ca967e1.tar.gz'
	[zigini-0.6.0-BSkB7UtYAAB6b6HEm3Pjj5WIy-uiuBYsNTNCUENVwL1t.tar.gz]='https://github.com/AshAmetrine/zigini/archive/085badbf90e25016f4609b5bde334689cdb41c5c.tar.gz'
	[zlua-0.1.0-hGRpC1yrBQD9E43yOh9oeuNDrmg2hQwCD_3GmJdI1bCn.tar.gz]='https://github.com/natecraddock/ziglua/archive/89b445c92113170c4ca2ff16b256cd24f300c743.tar.gz'
	[N-V-__8AAODpQgCVrpfzE2ze9FA_rOuByh3WKyIyk5iS_o9a.tar.gz]='https://github.com/LuaJIT/LuaJIT/archive/18b087cd2cd4ddc4a79782bf155383a689d5093d.tar.gz'
	[N-V-__8AAOEWBQDt5tNdIzIFY6n8DdZsCP-6MyLoNS20wgpA.tar.gz]='https://github.com/AnErrupTion/termbox2/archive/496730697c662893eec43192f48ff616c2539da6.tar.gz'
)

ZIG_SLOT="0.17"
inherit pam systemd zig

SRC_URI="
	https://github.com/fairyglade/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${ZBS_DEPENDENCIES_SRC_URI}
"

LICENSE="WTFPL-2"
SLOT="0"
KEYWORDS="amd64"
IUSE="X"

DEPEND="
	sys-libs/pam
	X? (
		x11-libs/libxcb
	)
"
RDEPEND="
	${DEPEND}
	app-misc/brightnessctl
	X? (
		x11-base/xorg-server
		x11-apps/xauth
		x11-apps/xrdb
	)
"

DOCS=( readme.md res/custom-sessions )

# https://github.com/ziglang/zig/issues/3382
QA_FLAGS_IGNORED="usr/bin/ly"

src_prepare() {
	zig_src_prepare

	sed -e "s|\$PREFIX_DIRECTORY|/usr|g" \
	-e "s|\$EXECUTABLE_NAME|ly|g" \
	-e "s|\$DEFAULT_TTY|7|g" \
	-e "s|\$CONFIG_DIRECTORY|/etc|g"\
	-i "${S}/res/${PN}@.service" \
	-i "${S}/res/${PN}-kmsconvt@.service" \
	-i "${S}/res/${PN}-openrc" \
	-i "${S}/res/config.ini" \
	-i "${S}/res/setup.sh" \
	-i "${S}/res/custom-sessions/README" || die
}

src_configure() {
	local my_zbs_args=(
		-Denable_x11_support=$(usex X true false)
		# yoiCore: our inittab has a login prompt on tty1 to tty6
		-Ddefault_tty=7
		-Dfallback_tty=7
	)

	zig_src_configure
}

src_install() {
	zig_src_install

	newinitd "${S}/res/${PN}-openrc" ${PN}

	systemd_dounit "${S}/res/${PN}@.service"
	systemd_dounit "${S}/res/${PN}-kmsconvt@.service"

	insinto "/etc/${PN}"
	doins "${S}/res/config.ini"

	exeinto "/etc/${PN}"
	doexe "${S}/res/setup.sh"
	doexe "${S}/res/startup.sh"

	insinto "/etc/${PN}/lang"
	doins "${S}/res/lang/"*.ini

	newpamd "${S}/res/pam.d/ly-linux" ly
	newpamd "${S}/res/pam.d/ly-linux-autologin" ly-autologin
}

pkg_postinst() {
	elog "To use it as the login screen (tty7): rc-update add ly default"
	elog "and remove the other login screen from the default runlevel."
}
