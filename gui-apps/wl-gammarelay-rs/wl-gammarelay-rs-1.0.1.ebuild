# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	anstyle@1.0.10
	anyhow@1.0.97
	autocfg@1.4.0
	bitflags@2.9.0
	bytemuck@1.22.0
	cfg-if@1.0.0
	cfg_aliases@0.1.1
	clap@4.5.32
	clap_builder@4.5.32
	clap_derive@4.5.32
	clap_lex@0.7.4
	equivalent@1.0.2
	hashbrown@0.15.2
	heck@0.5.0
	indexmap@2.8.0
	libc@0.2.171
	memchr@2.7.4
	memmap2@0.9.5
	memoffset@0.9.1
	nix@0.28.0
	proc-macro-crate@3.3.0
	proc-macro2@1.0.94
	quick-xml@0.37.2
	quote@1.0.40
	shmemfdrs2@1.0.0
	syn@2.0.100
	thiserror@1.0.69
	thiserror-impl@1.0.69
	toml_datetime@0.6.8
	toml_edit@0.22.24
	unicode-ident@1.0.18
	wayrs-client@1.3.0
	wayrs-core@1.0.4
	wayrs-proto-parser@3.0.1
	wayrs-protocols@0.14.7+1.41
	wayrs-scanner@0.15.4
	winnow@0.7.4
"

declare -A GIT_CRATES=(
	[rustbus]='https://github.com/KillingSpark/rustbus;5875f1fefc054ed4e2d91641f59a55b9eaee5be9;rustbus-%commit%/rustbus'
	[rustbus-service]='https://github.com/MaxVerevkin/rustbus-service;1bd3aef5fe2a646685c8e640c0f67a645eeaf41d;rustbus-service-%commit%'
	[rustbus-service-macros]='https://github.com/MaxVerevkin/rustbus-service;1bd3aef5fe2a646685c8e640c0f67a645eeaf41d;rustbus-service-%commit%/rustbus-service-macros'
	[rustbus_derive]='https://github.com/KillingSpark/rustbus;5875f1fefc054ed4e2d91641f59a55b9eaee5be9;rustbus-%commit%/rustbus_derive'
)

inherit cargo

DESCRIPTION="Control colour temperature and brightness of Wayland over D-Bus"
HOMEPAGE="https://github.com/MaxVerevkin/wl-gammarelay-rs"
SRC_URI="
	https://github.com/MaxVerevkin/wl-gammarelay-rs/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3"
# Dependent crate licenses
LICENSE+=" MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
