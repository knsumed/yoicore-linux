# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@0.7.18
	ansi_term@0.12.1
	assert_cmd@2.0.4
	atty@0.2.14
	autocfg@1.1.0
	bitflags@1.3.2
	bstr@0.2.17
	bytes@1.1.0
	camino@1.0.7
	cargo-platform@0.1.2
	cargo_metadata@0.14.2
	clap@2.34.0
	combine@4.6.4
	difflib@0.4.0
	doc-comment@0.3.3
	either@1.6.1
	float-cmp@0.9.0
	hashbrown@0.11.2
	heck@0.3.3
	hermit-abi@0.1.19
	indexmap@1.8.1
	itertools@0.10.3
	itoa@1.0.1
	lazy_static@1.4.0
	libc@0.2.125
	memchr@2.5.0
	normalize-line-endings@0.3.0
	num-traits@0.2.15
	pad@0.1.6
	predicates@2.1.1
	predicates-core@1.0.3
	predicates-tree@1.0.5
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.38
	quote@1.0.18
	regex@1.5.5
	regex-automata@0.1.10
	regex-syntax@0.6.25
	ryu@1.0.9
	semver@1.0.9
	serde@1.0.137
	serde_derive@1.0.137
	serde_json@1.0.81
	strsim@0.8.0
	structopt@0.3.26
	structopt-derive@0.4.18
	syn@1.0.92
	termtree@0.2.4
	textwrap@0.11.0
	toml_edit@0.14.3
	unicode-segmentation@1.9.0
	unicode-width@0.1.9
	unicode-xid@0.2.3
	vec_map@0.8.2
	version_check@0.9.4
	wait-timeout@0.2.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
"

inherit cargo

DESCRIPTION="Conveniently modify dependency features"
HOMEPAGE="https://github.com/Riey/cargo-feature"
SRC_URI="
	https://github.com/Riey/cargo-feature/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
