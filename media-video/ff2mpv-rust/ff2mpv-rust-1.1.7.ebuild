# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	equivalent@1.0.2
	hashbrown@0.15.3
	indexmap@2.9.0
	itoa@1.0.15
	memchr@2.7.4
	proc-macro2@1.0.95
	quote@1.0.40
	ryu@1.0.20
	serde@1.0.219
	serde_derive@1.0.219
	serde_json@1.0.140
	syn@2.0.101
	unicode-ident@1.0.18
	windows@0.61.1
	windows-collections@0.2.0
	windows-core@0.61.2
	windows-future@0.2.1
	windows-implement@0.60.0
	windows-interface@0.59.1
	windows-link@0.1.1
	windows-numerics@0.2.0
	windows-result@0.3.4
	windows-strings@0.4.2
	windows-threading@0.1.0
"

inherit cargo

DESCRIPTION="Native messaging host that opens browser videos in mpv"
HOMEPAGE="https://github.com/ryze312/ff2mpv-rust"
SRC_URI="
	https://github.com/ryze312/ff2mpv-rust/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	media-video/mpv
"

QA_FLAGS_IGNORED="usr/bin/.*"
