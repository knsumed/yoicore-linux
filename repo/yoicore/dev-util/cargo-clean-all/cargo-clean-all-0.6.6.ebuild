# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.5
	aligned@0.4.3
	android_system_properties@0.1.6
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	as-slice@0.2.1
	autocfg@1.5.1
	bitflags@2.13.1
	block2@0.6.2
	bumpalo@3.20.3
	bytefmt@0.1.7
	cc@1.4.4
	cfg-if@1.0.4
	cfg_aliases@0.2.2
	chrono@0.4.45
	clap@4.6.7
	clap_builder@4.6.7
	clap_derive@4.6.7
	clap_lex@1.1.0
	colorchoice@1.0.5
	colored@3.1.1
	console@0.16.4
	core-foundation-sys@0.8.7
	crossbeam-channel@0.5.17
	crossbeam-deque@0.8.7
	crossbeam-epoch@0.9.20
	crossbeam-utils@0.8.22
	ctrlc@3.5.2
	cvt@0.1.2
	dialoguer@0.12.0
	dispatch2@0.3.1
	either@1.18.0
	encode_unicode@1.0.0
	errno@0.3.14
	fastrand@2.5.0
	find-msvc-tools@0.1.11
	fs_at@0.2.1
	futures-core@0.3.34
	futures-task@0.3.34
	futures-util@0.3.34
	getrandom@0.4.3
	heck@0.5.0
	hermit-abi@0.5.2
	iana-time-zone@0.1.65
	iana-time-zone-haiku@0.1.2
	indicatif@0.18.6
	is_executable@1.0.6
	is_terminal_polyfill@1.70.2
	js-sys@0.3.104
	libc@0.2.189
	linux-raw-sys@0.12.1
	log@0.4.34
	memchr@2.8.3
	nix@0.29.0
	nix@0.31.3
	normpath@1.5.1
	num-traits@0.2.19
	num_cpus@1.17.0
	objc2@0.6.4
	objc2-encode@4.1.0
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	pin-project-lite@0.2.17
	portable-atomic@1.15.0
	proc-macro2@1.0.107
	quote@1.0.47
	r-efi@6.0.0
	rayon@1.12.0
	rayon-core@1.13.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	remove_dir_all@1.0.0
	rustix@1.1.4
	rustversion@1.0.23
	shell-words@1.1.1
	shlex@2.0.1
	slab@0.4.12
	stable_deref_trait@1.2.1
	strsim@0.11.1
	syn@2.0.119
	syn@3.0.4
	tempfile@3.27.0
	unicode-ident@1.0.24
	unicode-width@0.2.2
	unit-prefix@0.5.2
	utf8parse@0.2.2
	wasm-bindgen@0.2.127
	wasm-bindgen-macro@0.2.127
	wasm-bindgen-macro-support@0.2.127
	wasm-bindgen-shared@0.2.127
	web-time@1.1.0
	windows-core@0.62.2
	windows-implement@0.60.2
	windows-interface@0.59.3
	windows-link@0.2.1
	windows-result@0.4.1
	windows-strings@0.5.1
	windows-sys@0.52.0
	windows-sys@0.59.0
	windows-sys@0.61.2
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	zeroize@1.9.0
"

inherit cargo

DESCRIPTION="Recursively clean cargo target folders"
HOMEPAGE="https://github.com/dnlmlr/cargo-clean-all"
SRC_URI="
	https://github.com/dnlmlr/cargo-clean-all/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MPL-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
