# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Proxy for the Asterisk manager interface"
HOMEPAGE="https://github.com/davies147/astmanproxy/"
SRC_URI="https://github.com/davies147/${PN}/archive/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

PATCHES=(
	"${FILESDIR}"/${PN}-1.30.0-gentoo.patch
	"${FILESDIR}"/${PN}-1.28.2-fno-common.patch
	"${FILESDIR}"/${PN}-1.30.0-C23.patch
)

src_prepare() {
	default

	# Fix multilib
	sed -i -e "s#/usr/lib/#/usr/$(get_libdir)/#" Makefile \
		|| die "multilib sed failed"
}

src_configure() {
	tc-export CC
}

src_install() {
	dosbin astmanproxy
	# yoiCore: its input and output formats, it does not start without them
	exeinto /usr/$(get_libdir)/astmanproxy/modules
	doexe {xml,standard,csv,http}.so

	dodoc -r samples
	dodoc README.md VERSIONS

	insinto /etc/asterisk
	doins configs/astmanproxy.{conf,users}

	newinitd "${FILESDIR}"/astmanproxy.rc6 astmanproxy
}
