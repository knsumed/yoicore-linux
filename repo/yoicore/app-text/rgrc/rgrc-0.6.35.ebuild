# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.5
	alloca@0.4.0
	anes@0.1.6
	anstyle@1.0.14
	autocfg@1.5.1
	bit-set@0.8.0
	bit-vec@0.8.0
	bitflags@2.13.2
	bumpalo@3.20.3
	cast@0.3.0
	cc@1.4.6
	cfg-if@1.0.4
	ciborium@0.2.2
	ciborium-io@0.2.2
	ciborium-ll@0.2.2
	clap@4.6.6
	clap_builder@4.6.6
	clap_lex@1.1.0
	criterion@0.8.2
	criterion-plot@0.8.2
	crossbeam-deque@0.8.8
	crossbeam-epoch@0.9.21
	crossbeam-utils@0.8.23
	crunchy@0.2.4
	either@1.18.0
	errno@0.3.14
	fancy-regex@0.18.0
	fastrand@2.5.0
	find-msvc-tools@0.1.12
	futures-core@0.3.34
	futures-task@0.3.34
	futures-util@0.3.34
	getrandom@0.3.4
	half@2.7.1
	itertools@0.13.0
	itoa@1.0.18
	js-sys@0.3.105
	libc@0.2.189
	libmimalloc-sys@0.1.49
	linux-raw-sys@0.12.1
	memchr@2.8.3
	mimalloc@0.1.52
	num-traits@0.2.19
	once_cell@1.21.4
	oorandom@11.1.5
	page_size@0.6.0
	pin-project-lite@0.2.17
	plotters@0.3.7
	plotters-backend@0.3.7
	plotters-svg@0.3.7
	proc-macro2@1.0.107
	quote@1.0.47
	r-efi@5.3.0
	rayon@1.12.0
	rayon-core@1.13.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-lite@0.1.9
	regex-syntax@0.8.11
	rustix@1.1.5
	rustversion@1.0.23
	same-file@1.0.6
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.151
	shlex@2.0.1
	slab@0.4.12
	syn@2.0.119
	syn@3.0.5
	tempfile@3.27.0
	tinytemplate@1.2.1
	unicode-ident@1.0.24
	walkdir@2.5.0
	wasip2@1.0.4+wasi-0.2.12
	wasm-bindgen@0.2.128
	wasm-bindgen-macro@0.2.128
	wasm-bindgen-macro-support@0.2.128
	wasm-bindgen-shared@0.2.128
	web-sys@0.3.105
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.61.2
	wit-bindgen@0.57.1
	zerocopy@0.8.57
	zerocopy-derive@0.8.57
	zmij@1.0.23
"

inherit cargo

DESCRIPTION="Generic colouriser for command output, a fast rewrite of grc"
HOMEPAGE="https://github.com/lazywalker/rgrc"
SRC_URI="
	https://github.com/lazywalker/rgrc/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
