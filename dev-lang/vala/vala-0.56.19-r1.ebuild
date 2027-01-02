# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2

DESCRIPTION="Compiler for the GObject type system"
HOMEPAGE="https://vala.dev"

LICENSE="LGPL-2.1+"
SLOT="0.56"
KEYWORDS="amd64"
IUSE="test valadoc"
RESTRICT="!test? ( test )"

RDEPEND="
	>=dev-libs/glib-2.48.0:2
	>=dev-libs/vala-common-${PV}
	valadoc? ( >=media-gfx/graphviz-2.16 )
"
DEPEND="${RDEPEND}
	>=dev-libs/gobject-introspection-1.82.0-r2
	test? (
		dev-libs/dbus-glib
		>=dev-libs/glib-2.26:2
	)
"
BDEPEND="
	dev-libs/libxslt
	app-alternatives/lex
	virtual/pkgconfig
	app-alternatives/yacc
"

src_configure() {
	# weasyprint enables generation of PDF from HTML
	gnome2_src_configure \
		--disable-unversioned \
		$(use_enable valadoc) \
		VALAC=: \
		WEASYPRINT=:
}

src_install() {
	default
	find "${D}" -name "*.la" -delete || die

	# yoiCore: one version, so the plain names work too. Not by the option of
	# configure: it installs files of dev-libs/vala-common again.
	local name
	for name in vala valac vapigen vala-gen-introspect $(usev valadoc); do
		dosym ${name}-${SLOT} /usr/bin/${name}
	done
}
