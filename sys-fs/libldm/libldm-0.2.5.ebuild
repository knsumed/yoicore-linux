# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="A tool and library for managing Microsoft Windows Dynamic Disks"
HOMEPAGE="https://github.com/mdbooth/libldm"
SRC_URI="
	https://github.com/mdbooth/libldm/archive/refs/tags/libldm-${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/libldm-libldm-${PV}"

LICENSE="LGPL-3+ GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/json-glib
	sys-apps/util-linux
	sys-fs/lvm2
	sys-libs/readline:=
	sys-libs/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/gtk-doc
	virtual/pkgconfig
"

src_prepare() {
	default
	gtkdocize || die
	eautoreconf
}

src_configure() {
	econf --disable-static --disable-gtk-doc
}

src_compile() {
	emake CFLAGS="${CFLAGS} -Wno-error"
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
