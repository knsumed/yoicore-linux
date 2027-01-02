# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	aho-corasick@1.1.3
	ansi_term@0.12.1
	atty@0.2.14
	az@1.2.1
	bitflags@1.3.2
	bitflags@2.9.0
	bumpalo@3.17.0
	cc@1.2.19
	cfg-if@1.0.0
	dirs@3.0.2
	dirs-next@2.0.0
	dirs-sys@0.3.7
	dirs-sys-next@0.1.2
	fs2@0.4.3
	getrandom@0.2.15
	gmp-mpfr-sys@1.6.8
	hermit-abi@0.1.19
	js-sys@0.3.77
	lazy_static@1.5.0
	libc@0.2.172
	libm@0.2.11
	libredox@0.1.3
	log@0.4.27
	memchr@2.7.4
	minicov@0.3.7
	nix@0.19.1
	once_cell@1.21.3
	proc-macro2@1.0.95
	quote@1.0.40
	redox_users@0.4.6
	regex@1.11.1
	regex-automata@0.4.9
	regex-syntax@0.8.5
	rug@1.28.1
	rustversion@1.0.20
	rustyline@7.1.0
	same-file@1.0.6
	scopeguard@1.2.0
	seahorse@1.1.2
	serde@1.0.219
	serde_derive@1.0.219
	shlex@1.3.0
	syn@1.0.109
	syn@2.0.100
	test-case@1.2.3
	thiserror@1.0.69
	thiserror-impl@1.0.69
	toml@0.5.11
	unicode-ident@1.0.18
	unicode-segmentation@1.12.0
	unicode-width@0.1.14
	utf8parse@0.2.2
	version_check@0.9.5
	walkdir@2.5.0
	wasi@0.11.0+wasi-snapshot-preview1
	wasm-bindgen@0.2.100
	wasm-bindgen-backend@0.2.100
	wasm-bindgen-futures@0.4.50
	wasm-bindgen-macro@0.2.100
	wasm-bindgen-macro-support@0.2.100
	wasm-bindgen-shared@0.2.100
	wasm-bindgen-test@0.3.50
	wasm-bindgen-test-macro@0.3.50
	web-sys@0.3.77
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.9
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.1.3
	windows-sys@0.59.0
	windows-sys@0.60.2
	windows-targets@0.52.6
	windows-targets@0.53.3
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_gnullvm@0.53.0
	windows_aarch64_msvc@0.52.6
	windows_aarch64_msvc@0.53.0
	windows_i686_gnu@0.52.6
	windows_i686_gnu@0.53.0
	windows_i686_gnullvm@0.52.6
	windows_i686_gnullvm@0.53.0
	windows_i686_msvc@0.52.6
	windows_i686_msvc@0.53.0
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnu@0.53.0
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_gnullvm@0.53.0
	windows_x86_64_msvc@0.52.6
	windows_x86_64_msvc@0.53.0
	winres@0.1.12
"

inherit cargo

DESCRIPTION="Calculator with user functions, complex numbers and integration"
HOMEPAGE="https://github.com/PaddiM8/kalker"
SRC_URI="
	https://github.com/PaddiM8/kalker/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" LGPL-3+ Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"

DEPEND="
	dev-libs/gmp:=
	dev-libs/mpfr:=
"
RDEPEND="${DEPEND}"

src_compile() {
	cargo_src_compile --manifest-path cli/Cargo.toml --features use-system-libs
}

src_install() {
	cargo_src_install --path cli --features use-system-libs
	einstalldocs
}
