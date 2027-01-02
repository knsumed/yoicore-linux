# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	clipboard-win@5.4.1
	displaydoc@0.2.5
	error-code@3.3.2
	form_urlencoded@1.2.2
	home@0.5.11
	icu_collections@2.0.0
	icu_locale_core@2.0.0
	icu_normalizer@2.0.0
	icu_normalizer_data@2.0.0
	icu_properties@2.0.1
	icu_properties_data@2.0.1
	icu_provider@2.0.0
	idna@1.1.0
	idna_adapter@1.2.1
	litemap@0.8.0
	percent-encoding@2.3.2
	pico-args@0.5.0
	potential_utf@0.1.3
	proc-macro2@1.0.101
	quote@1.0.41
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	smallvec@1.15.1
	stable_deref_trait@1.2.0
	syn@2.0.106
	synstructure@0.13.2
	tinystr@0.8.1
	unicode-ident@1.0.19
	url@2.5.7
	utf8_iter@1.0.4
	windows-sys@0.59.0
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	writeable@0.6.1
	yoke@0.8.0
	yoke-derive@0.8.0
	zerofrom@0.1.6
	zerofrom-derive@0.1.6
	zerotrie@0.2.2
	zerovec@0.11.4
	zerovec-derive@0.11.1
"

inherit cargo

DESCRIPTION="A tool to clone git repositories to a standard location organised by domain and path"
HOMEPAGE="https://github.com/wezm/git-grab"
SRC_URI="
	https://github.com/wezm/git-grab/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" Boost-1.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
