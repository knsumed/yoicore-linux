# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.76.0"

CRATES="
	anstream@0.6.18
	anstyle@1.0.10
	anstyle-parse@0.2.6
	anstyle-query@1.1.2
	anstyle-wincon@3.0.7
	anyhow@1.0.100
	clap@4.5.56
	clap_builder@4.5.56
	clap_derive@4.5.55
	clap_lex@0.7.4
	colorchoice@1.0.3
	either@1.15.0
	equivalent@1.0.2
	hashbrown@0.15.2
	heck@0.5.0
	indexmap@2.11.4
	is_terminal_polyfill@1.70.1
	itertools@0.14.0
	itoa@1.0.15
	lazy_static@1.5.0
	memchr@2.7.4
	once_cell@1.21.3
	proc-macro2@1.0.94
	quote@1.0.40
	ryu@1.0.20
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_json@1.0.140
	serde_spanned@1.0.4
	strsim@0.11.1
	swayipc@4.0.0
	swayipc-types@2.0.1
	syn@2.0.100
	thiserror@2.0.18
	thiserror-impl@2.0.18
	toml@0.9.11+spec-1.1.0
	toml_datetime@0.7.5+spec-1.1.0
	toml_parser@1.0.6+spec-1.1.0
	toml_writer@1.0.6+spec-1.1.0
	unicode-ident@1.0.18
	utf8parse@0.2.2
	windows-sys@0.59.0
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	winnow@0.7.13
"

inherit cargo

DESCRIPTION="Name Sway workspaces after their windows"
HOMEPAGE="https://github.com/pedroscaff/swaywsr"
SRC_URI="
	https://github.com/pedroscaff/swaywsr/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	gui-wm/sway
"

QA_FLAGS_IGNORED="usr/bin/.*"
