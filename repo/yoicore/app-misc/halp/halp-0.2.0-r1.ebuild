# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.74.0"

CRATES="
	adler@1.0.2
	anstream@0.6.14
	anstyle@1.0.7
	anstyle-parse@0.2.4
	anstyle-query@1.1.0
	anstyle-wincon@3.0.3
	base64@0.22.1
	bitflags@2.5.0
	cc@1.0.99
	cfg-if@1.0.0
	clap@4.5.7
	clap_builder@4.5.7
	clap_complete@4.5.6
	clap_derive@4.5.5
	clap_lex@0.7.1
	clap_mangen@0.2.21
	colorchoice@1.0.1
	colored@2.1.0
	console@0.15.8
	crc32fast@1.4.2
	dialoguer@0.11.0
	diff@0.1.13
	dirs@5.0.1
	dirs-sys@0.4.1
	encode_unicode@0.3.6
	equivalent@1.0.1
	errno@0.3.9
	flate2@1.0.30
	form_urlencoded@1.2.1
	getrandom@0.2.15
	hashbrown@0.14.5
	heck@0.5.0
	idna@0.5.0
	indexmap@2.2.6
	is_terminal_polyfill@1.70.0
	lazy_static@1.4.0
	libc@0.2.155
	libredox@0.1.3
	linux-raw-sys@0.4.14
	log@0.4.21
	memchr@2.7.4
	miniz_oxide@0.7.4
	once_cell@1.19.0
	option-ext@0.2.0
	percent-encoding@2.3.1
	pretty_assertions@1.4.0
	proc-macro2@1.0.85
	process_control@4.1.0
	quote@1.0.36
	redox_users@0.4.5
	ring@0.17.8
	roff@0.2.1
	rustix@0.38.34
	rustls@0.22.4
	rustls-pki-types@1.7.0
	rustls-webpki@0.102.4
	serde@1.0.203
	serde_derive@1.0.203
	serde_spanned@0.6.6
	shell-words@1.1.0
	signal-hook@0.3.17
	signal-hook-registry@1.4.2
	spin@0.9.8
	strsim@0.11.1
	subtle@2.6.0
	syn@2.0.66
	terminal_size@0.3.0
	thiserror@1.0.61
	thiserror-impl@1.0.61
	tinyvec@1.6.0
	tinyvec_macros@0.1.1
	toml@0.8.14
	toml_datetime@0.6.6
	toml_edit@0.22.14
	unicode-bidi@0.3.15
	unicode-ident@1.0.12
	unicode-normalization@0.1.23
	unicode-width@0.1.13
	untrusted@0.9.0
	ureq@2.9.7
	url@2.5.2
	utf8parse@0.2.2
	wasi@0.11.0+wasi-snapshot-preview1
	webpki-roots@0.26.3
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-targets@0.48.5
	windows-targets@0.52.5
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.5
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.5
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.5
	windows_i686_gnullvm@0.52.5
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.5
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.5
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.5
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.5
	winnow@0.6.13
	yansi@0.5.1
	zeroize@1.8.1
"

inherit cargo

DESCRIPTION="A CLI tool to get help with CLI tools"
HOMEPAGE="https://github.com/orhun/halp"
SRC_URI="
	https://github.com/orhun/halp/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" BSD ISC MIT MPL-2.0 Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"

src_install() {
	cargo_src_install
	# yoiCore: helpers of the build and the tests
	rm "${ED}"/usr/bin/halp-completions "${ED}"/usr/bin/halp-mangen "${ED}"/usr/bin/halp-test || die
}
