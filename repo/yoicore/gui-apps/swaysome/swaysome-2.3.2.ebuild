# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	anstream@0.6.4
	anstyle@1.0.4
	anstyle-parse@0.2.2
	anstyle-query@1.0.0
	anstyle-wincon@3.0.1
	assert-json-diff@2.0.2
	byteorder@1.5.0
	clap@4.4.8
	clap_builder@4.4.8
	clap_derive@4.4.7
	clap_lex@0.6.0
	colorchoice@1.0.0
	heck@0.4.1
	itoa@1.0.9
	proc-macro2@1.0.69
	quote@1.0.33
	ryu@1.0.15
	serde@1.0.192
	serde_derive@1.0.192
	serde_json@1.0.108
	strsim@0.10.0
	syn@2.0.39
	unicode-ident@1.0.12
	utf8parse@0.2.1
	windows-sys@0.48.0
	windows-targets@0.48.5
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_msvc@0.48.5
	windows_i686_gnu@0.48.5
	windows_i686_msvc@0.48.5
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_msvc@0.48.5
"

inherit cargo

DESCRIPTION="Numbered workspaces for each screen, for sway and i3"
HOMEPAGE="https://gitlab.com/hyask/swaysome"
SRC_URI="
	https://gitlab.com/hyask/swaysome/-/archive/${PV}/${P}.tar.gz -> ${P}.gl.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	cargo_src_install
	einstalldocs
}
