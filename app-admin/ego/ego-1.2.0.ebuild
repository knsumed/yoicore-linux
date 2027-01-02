# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.88.0"

CRATES="
	acl-sys@1.2.2
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	bitflags@1.3.2
	bitflags@2.10.0
	cfg-if@1.0.4
	cfg_aliases@0.2.1
	clap@4.5.54
	clap_builder@4.5.54
	clap_complete@4.5.65
	clap_lex@0.7.6
	colorchoice@1.0.4
	is_terminal_polyfill@1.70.2
	libc@0.2.179
	libloading@0.9.0
	log@0.4.29
	memchr@2.7.6
	nix@0.30.1
	normalize-line-endings@0.3.0
	once_cell_polyfill@1.70.2
	posix-acl@1.2.0
	quick-xml@0.30.0
	shell-words@1.1.1
	similar@2.7.0
	simple-error@0.3.2
	snapbox@0.6.23
	snapbox-macros@0.4.0
	strsim@0.11.1
	testing_logger@0.1.1
	utf8parse@0.2.2
	windows-link@0.2.1
	windows-sys@0.61.2
	xcb@1.7.0
"

inherit cargo

DESCRIPTION="Run desktop applications as another local user"
HOMEPAGE="https://github.com/intgr/ego"
SRC_URI="
	https://github.com/intgr/ego/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD ISC LGPL-2.1"
SLOT="0"
KEYWORDS="amd64"


QA_FLAGS_IGNORED="usr/bin/.*"

src_install() {
	cargo_src_install
	insinto /usr/share/polkit-1/rules.d
	doins varia/ego.rules
	einstalldocs
}
