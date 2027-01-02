# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.4
	autocfg@1.5.0
	bitflags@2.11.0
	block@0.1.6
	cairo-rs@0.20.12
	cairo-sys-rs@0.20.10
	cc@1.2.58
	cfg-expr@0.20.7
	env_logger@0.10.2
	equivalent@1.0.2
	field-offset@0.3.6
	find-msvc-tools@0.1.9
	futures-channel@0.3.32
	futures-core@0.3.32
	futures-executor@0.3.32
	futures-io@0.3.32
	futures-macro@0.3.32
	futures-task@0.3.32
	futures-util@0.3.32
	gdk-pixbuf@0.20.10
	gdk-pixbuf-sys@0.20.10
	gdk4@0.9.6
	gdk4-sys@0.9.6
	gettext-rs@0.7.7
	gettext-sys@0.26.0
	gio@0.20.12
	gio-sys@0.20.10
	glib@0.20.12
	glib-macros@0.20.12
	glib-sys@0.20.10
	gobject-sys@0.20.10
	graphene-rs@0.20.10
	graphene-sys@0.20.10
	gsk4@0.9.6
	gsk4-sys@0.9.6
	gtk4@0.9.7
	gtk4-macros@0.9.5
	gtk4-sys@0.9.6
	hashbrown@0.16.1
	heck@0.5.0
	hermit-abi@0.5.2
	humantime@2.3.0
	indexmap@2.13.0
	is-terminal@0.4.17
	lazy_static@1.5.0
	libadwaita@0.7.2
	libadwaita-sys@0.7.2
	libc@0.2.183
	locale_config@0.3.0
	log@0.4.29
	malloc_buf@0.0.6
	memchr@2.8.0
	memoffset@0.9.1
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.21.4
	pango@0.20.12
	pango-sys@0.20.10
	pin-project-lite@0.2.17
	pkg-config@0.3.32
	pretty_env_logger@0.5.0
	proc-macro-crate@3.5.0
	proc-macro2@1.0.106
	quote@1.0.45
	regex@1.12.3
	regex-automata@0.4.14
	regex-syntax@0.8.10
	rustc_version@0.4.1
	semver@1.0.27
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_spanned@1.1.0
	shlex@1.3.0
	slab@0.4.12
	smallvec@1.15.1
	syn@2.0.117
	system-deps@7.0.7
	target-lexicon@0.13.3
	temp-dir@0.1.16
	termcolor@1.4.1
	toml@0.9.12+spec-1.1.0
	toml_datetime@0.7.5+spec-1.1.0
	toml_datetime@1.1.0+spec-1.1.0
	toml_edit@0.25.8+spec-1.1.0
	toml_parser@1.1.0+spec-1.1.0
	toml_writer@1.1.0+spec-1.1.0
	unicode-ident@1.0.24
	version-compare@0.2.1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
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
	winnow@0.7.15
	winnow@1.0.0
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Provides a simple interface to test/practice regular expressions"
HOMEPAGE="https://gitlab.gnome.org/World/Wildcard"
SRC_URI="
	https://gitlab.gnome.org/World/Wildcard/-/archive/v${PV}/Wildcard-v${PV}.tar.bz2 -> ${P}.tar.bz2
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/Wildcard-v${PV}"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	x11-libs/cairo
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/appstream
	dev-util/blueprint-compiler
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_configure() {
	meson_src_configure
	# upstream sets CARGO_HOME to this directory: point it to the vendored crates
	ln -s "${CARGO_HOME}" "${BUILD_DIR}/cargo-home" || die
}

src_compile() {
	meson_src_compile
}

src_install() {
	meson_src_install
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
