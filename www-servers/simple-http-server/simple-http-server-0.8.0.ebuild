# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.88.0"

CRATES="
	adler2@2.0.1
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	atomic-waker@1.1.2
	axum@0.8.8
	axum-core@0.5.6
	base64@0.22.1
	bitflags@2.11.0
	bytes@1.11.1
	cc@1.2.57
	cfg-if@1.0.4
	clap@4.6.0
	clap_builder@4.6.0
	clap_lex@1.1.0
	colorchoice@1.0.5
	crc32fast@1.5.0
	deranged@0.5.8
	encoding_rs@0.8.35
	find-msvc-tools@0.1.9
	flate2@1.1.9
	foreign-types@0.3.2
	foreign-types-shared@0.1.1
	futures-channel@0.3.32
	futures-core@0.3.32
	futures-task@0.3.32
	futures-util@0.3.32
	http@1.4.0
	http-body@1.0.1
	http-body-util@0.1.3
	httparse@1.10.1
	httpdate@1.0.3
	hyper@1.8.1
	hyper-util@0.1.20
	is_terminal_polyfill@1.70.2
	itoa@1.0.17
	libc@0.2.183
	matchit@0.8.4
	memchr@2.8.0
	mime@0.3.17
	mime_guess@2.0.5
	miniz_oxide@0.8.9
	mio@1.1.1
	multer@3.1.0
	num-conv@0.2.0
	num_threads@0.1.7
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	openssl@0.10.76
	openssl-macros@0.1.1
	openssl-src@300.5.5+3.5.5
	openssl-sys@0.9.112
	percent-encoding@2.3.2
	pin-project-lite@0.2.17
	pin-utils@0.1.0
	pkg-config@0.3.32
	powerfmt@0.2.0
	proc-macro2@1.0.106
	quote@1.0.45
	serde_core@1.0.228
	serde_derive@1.0.228
	shlex@1.3.0
	simd-adler32@0.3.8
	slab@0.4.12
	smallvec@1.15.1
	socket2@0.6.3
	spin@0.9.8
	strsim@0.11.1
	syn@2.0.117
	sync_wrapper@1.0.2
	time@0.3.47
	time-core@0.1.8
	time-macros@0.2.27
	tokio@1.50.0
	tokio-macros@2.6.1
	tokio-openssl@0.6.5
	tower@0.5.3
	tower-layer@0.3.3
	tower-service@0.3.3
	unicase@2.9.0
	unicode-ident@1.0.24
	utf8parse@0.2.2
	vcpkg@0.2.15
	version_check@0.9.5
	wasi@0.11.1+wasi-snapshot-preview1
	windows-link@0.2.1
	windows-sys@0.61.2
"

inherit cargo

DESCRIPTION="Simple static file server for the command line"
HOMEPAGE="https://github.com/TheWaWaR/simple-http-server"
SRC_URI="
	https://github.com/TheWaWaR/simple-http-server/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_configure() {
	export OPENSSL_NO_VENDOR=1
	cargo_src_configure
}
