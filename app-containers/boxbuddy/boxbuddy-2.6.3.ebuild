# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.3
	async-channel@2.3.1
	autocfg@1.4.0
	bitflags@2.6.0
	block@0.1.6
	cairo-rs@0.20.7
	cairo-sys-rs@0.20.7
	cc@1.1.30
	cfg-expr@0.17.2
	concurrent-queue@2.5.0
	crossbeam-utils@0.8.21
	equivalent@1.0.1
	event-listener@5.3.1
	event-listener-strategy@0.5.3
	field-offset@0.3.6
	futures-channel@0.3.31
	futures-core@0.3.31
	futures-executor@0.3.31
	futures-io@0.3.31
	futures-macro@0.3.31
	futures-task@0.3.31
	futures-util@0.3.31
	gdk-pixbuf@0.20.7
	gdk-pixbuf-sys@0.20.7
	gdk4@0.9.5
	gdk4-sys@0.9.5
	gettext-rs@0.7.2
	gettext-sys@0.22.5
	gio@0.20.7
	gio-sys@0.20.8
	glib@0.20.7
	glib-macros@0.20.7
	glib-sys@0.20.7
	gobject-sys@0.20.7
	graphene-rs@0.20.7
	graphene-sys@0.20.7
	gsk4@0.9.5
	gsk4-sys@0.9.5
	gtk4@0.9.5
	gtk4-macros@0.9.5
	gtk4-sys@0.9.5
	hashbrown@0.15.2
	heck@0.5.0
	indexmap@2.6.0
	lazy_static@1.5.0
	libadwaita@0.7.1
	libadwaita-sys@0.7.1
	libc@0.2.159
	locale_config@0.3.0
	malloc_buf@0.0.6
	memchr@2.7.4
	memoffset@0.9.1
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	pango@0.20.7
	pango-sys@0.20.7
	parking@2.2.1
	pin-project-lite@0.2.14
	pin-utils@0.1.0
	pkg-config@0.3.31
	proc-macro-crate@3.2.0
	proc-macro2@1.0.87
	quote@1.0.37
	regex@1.11.0
	regex-automata@0.4.8
	regex-syntax@0.8.5
	rustc_version@0.4.1
	semver@1.0.23
	serde@1.0.210
	serde_derive@1.0.210
	serde_spanned@0.6.8
	shlex@1.3.0
	slab@0.4.9
	smallvec@1.13.2
	syn@2.0.79
	system-deps@7.0.3
	target-lexicon@0.12.16
	temp-dir@0.1.14
	toml@0.8.2
	toml_datetime@0.6.8
	toml_edit@0.20.2
	toml_edit@0.22.22
	unicode-ident@1.0.13
	version-compare@0.2.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.52.0
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	winnow@0.5.40
	winnow@0.6.20
"

inherit cargo desktop gnome2-utils xdg

DESCRIPTION="Graphical user interface for Distrobox"
HOMEPAGE="https://github.com/Dvlv/BoxBuddyRS"
SRC_URI="
	https://github.com/Dvlv/BoxBuddyRS/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/BoxBuddyRS-${PV}"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-containers/distrobox
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_install() {
	cargo_src_install
	domenu io.github.dvlv.boxbuddyrs.desktop
	doicon -s scalable icons/io.github.dvlv.boxbuddyrs.svg
	insinto /usr/share/boxbuddy/icons
	doins icons/*.svg
	insinto /usr/share/glib-2.0/schemas
	doins io.github.dvlv.boxbuddyrs.gschema.xml
	insinto /usr/share/metainfo
	doins io.github.dvlv.boxbuddyrs.metainfo.xml
	local mo
	for mo in po/*/LC_MESSAGES/boxbuddyrs.mo; do
		insinto /usr/share/locale/${mo:3:-14}
		doins ${mo}
	done
	einstalldocs
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
