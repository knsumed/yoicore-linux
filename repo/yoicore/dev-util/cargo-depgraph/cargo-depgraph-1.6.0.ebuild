# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	anstream@0.6.4
	anstyle@1.0.4
	anstyle-parse@0.2.3
	anstyle-query@1.0.1
	anstyle-wincon@3.0.2
	anyhow@1.0.75
	camino@1.1.6
	cargo-platform@0.1.5
	cargo_metadata@0.18.1
	clap@4.4.11
	clap_builder@4.4.11
	clap_lex@0.6.0
	colorchoice@1.0.0
	equivalent@1.0.1
	fixedbitset@0.4.2
	hashbrown@0.14.3
	indexmap@2.1.0
	itoa@1.0.9
	petgraph@0.6.4
	proc-macro2@1.0.70
	quote@1.0.33
	ryu@1.0.15
	semver@1.0.20
	serde@1.0.193
	serde_derive@1.0.193
	serde_json@1.0.108
	strsim@0.10.0
	syn@2.0.39
	thiserror@1.0.50
	thiserror-impl@1.0.50
	unicode-ident@1.0.12
	utf8parse@0.2.1
	windows-sys@0.52.0
	windows-targets@0.52.0
	windows_aarch64_gnullvm@0.52.0
	windows_aarch64_msvc@0.52.0
	windows_i686_gnu@0.52.0
	windows_i686_msvc@0.52.0
	windows_x86_64_gnu@0.52.0
	windows_x86_64_gnullvm@0.52.0
	windows_x86_64_msvc@0.52.0
"

inherit cargo

DESCRIPTION="Creates dependency graphs for cargo projects using cargo metadata and graphviz"
HOMEPAGE="https://github.com/jplatte/cargo-depgraph"
SRC_URI="
	https://github.com/jplatte/cargo-depgraph/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
