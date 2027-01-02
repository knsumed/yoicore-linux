# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.88.0"

CRATES="
	anstream@1.0.1
	anstyle@1.0.15
	anstyle-parse@1.0.1
	anstyle-query@1.1.6
	anstyle-wincon@3.0.12
	anyhow@1.0.105
	autocfg@1.5.1
	bitflags@2.13.2
	camino@1.2.6
	cargo-config2@0.1.49
	cargo-options@0.8.1
	cargo-platform@0.3.2
	cargo_metadata@0.23.1
	cfg-if@1.0.5
	clap@4.6.10
	clap_builder@4.6.10
	clap_derive@4.6.9
	clap_lex@1.1.2
	colorchoice@1.0.6
	crc@3.4.0
	crc-catalog@2.5.0
	dirs@7.0.0
	dirs-sys@0.5.0
	equivalent@1.0.3
	errno@0.3.15
	fastrand@2.5.0
	fat-macho@0.5.0
	fs-err@3.3.2
	getrandom@0.4.4
	goblin@0.10.7
	hashbrown@0.17.2
	heck@0.5.0
	indexmap@2.15.0
	is_terminal_polyfill@1.70.2
	itoa@1.0.19
	libc@0.2.191
	libredox@0.1.25
	linux-raw-sys@0.12.1
	log@0.4.35
	memchr@2.8.4
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	option-ext@0.2.0
	path-slash@0.2.1
	plain@0.2.3
	proc-macro2@1.0.107
	quote@1.0.47
	r-efi@7.2.0
	redox_users@0.5.3
	rustc_version@0.4.1
	rustflags@0.1.7
	rustix@1.1.6
	scroll@0.13.0
	scroll_derive@0.13.2
	semver@1.0.28
	serde@1.0.230
	serde_core@1.0.230
	serde_derive@1.0.230
	serde_json@1.0.157
	serde_spanned@1.1.3
	shell-words@1.1.1
	strsim@0.11.1
	syn@3.0.10
	target-lexicon@0.13.6
	tempfile@3.27.0
	terminal_size@0.4.4
	thiserror@2.0.21
	thiserror-impl@2.0.21
	toml@1.2.3+spec-1.1.0
	toml_datetime@1.1.3+spec-1.1.0
	toml_parser@1.1.7+spec-1.1.0
	toml_writer@1.2.0+spec-1.1.0
	unicode-ident@1.0.27
	utf8parse@0.2.2
	which@8.0.7
	windows-link@0.101.0
	windows-link@0.2.1
	windows-sys@0.101.0
	windows-sys@0.61.2
	winnow@1.0.5
	zmij@1.0.23
"

inherit cargo

DESCRIPTION="Compile Cargo project with zig as linker"
HOMEPAGE="https://github.com/rust-cross/cargo-zigbuild"
SRC_URI="
	https://github.com/rust-cross/cargo-zigbuild/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MPL-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
