# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit toolchain-funcs

DESCRIPTION="A serialmail is a collection of tools for passing mail across serial links"
HOMEPAGE="http://cr.yp.to/serialmail.html"
# Gentoo's patch set (SMTP AUTH and fixes) is gone from every mirror: this is upstream's serialmail.
SRC_URI="mirror://gentoo/${P}.tar.gz
	https://cr.yp.to/software/${P}.tar.gz"

LICENSE="public-domain"
SLOT="0"
KEYWORDS="amd64"
IUSE="static"
RESTRICT="test"

BDEPEND="sys-apps/groff"
DEPEND=">=sys-apps/ucspi-tcp-0.88"
RDEPEND="
	${DEPEND}
	virtual/daemontools
"

PATCHES=(
	"${FILESDIR}"/${P}-implicit.patch
	"${FILESDIR}"/${PN}-0.75-respect-AR-RANLIB.patch
)

src_prepare() {
	default

	use static && LDFLAGS+="${LDFLAGS} -static"

	# errno is no plain variable since glibc 2.3
	sed -i -e 's:^extern int errno;$:#include <errno.h>:' error.h || die

	echo "${EPREFIX}/usr" > conf-home || die
	echo "$(tc-getCC) ${CFLAGS}" > conf-cc || die
	echo "$(tc-getCC) ${LDFLAGS}" > conf-ld || die
}

src_compile() {
	sed -i -e '/(man|doc)/d' hier.c || die

	tc-export AR RANLIB
	emake it man
}

src_install() {
	dobin serialsmtp serialqmtp maildirsmtp maildirserial maildirqmtp

	dodoc AUTOTURN CHANGES FROMISP SYSDEPS THANKS TOISP \
		BLURB FILES INSTALL README TARGETS TODO VERSION

	doman maildirqmtp.1 maildirserial.1 maildirsmtp.1 \
		serialqmtp.1 serialsmtp.1
}
