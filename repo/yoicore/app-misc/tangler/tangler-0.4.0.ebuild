# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.4
	cfg-if@1.0.4
	equivalent@1.0.2
	futures-core@0.3.32
	futures-macro@0.3.32
	futures-task@0.3.32
	futures-timer@3.0.3
	futures-util@0.3.32
	glob@0.3.3
	hashbrown@0.17.0
	indexmap@2.14.0
	memchr@2.8.0
	pin-project-lite@0.2.17
	proc-macro-crate@3.5.0
	proc-macro2@1.0.106
	quote@1.0.45
	regex@1.12.3
	regex-automata@0.4.14
	regex-syntax@0.8.10
	relative-path@1.9.3
	rstest@0.26.1
	rstest_macros@0.26.1
	rustc_version@0.4.1
	semver@1.0.28
	serde_core@1.0.228
	serde_derive@1.0.228
	slab@0.4.12
	syn@2.0.117
	testresult@0.4.1
	toml_datetime@1.1.1+spec-1.1.0
	toml_edit@0.25.11+spec-1.1.0
	toml_parser@1.1.2+spec-1.1.0
	unicode-ident@1.0.24
	winnow@1.0.1
"

inherit cargo

DESCRIPTION="Extracts (tangles) code fragments from Markdown documents"
HOMEPAGE="https://github.com/wiktor-k/tangler"
SRC_URI="
	https://github.com/wiktor-k/tangler/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
