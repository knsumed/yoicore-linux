# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit toolchain-funcs udev

DESCRIPTION="Support for printing to ZjStream-based printers"
HOMEPAGE="http://foo2zjs.rkkda.com/"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
IUSE="test"

RESTRICT="!test? ( test )"

RDEPEND="net-print/cups
	app-alternatives/bc
	>=net-print/cups-filters-1.0.43-r1[foomatic]
	virtual/udev"
DEPEND="${RDEPEND}
	app-arch/unzip
	app-editors/vim
	net-misc/wget
	sys-apps/ed
	test? ( sys-process/time )"

SRC_URI="https://dev.gentoo.org/~zerochaos/distfiles/${P}.tar.xz"

src_prepare() {
	eapply "${FILESDIR}/${PN}-udev.patch"\
		"${FILESDIR}/${PN}-usbbackend.patch"

	# Prevent an access violation.
	sed -e "s~/etc~${D}/etc~g" -i Makefile || die

	# Prevent an access violation, do not create symlinks on live file system
	# during installation.
	sed -e 's/ install-filter / /g' -i Makefile || die

	# HP's firmware and the colour profiles of the printer makers may not be
	# given away. The wrappers print without a profile when there is none.
	rm sihp*.img *.icm crd/qpdl/CLP-* || die
	sed -e 's~^PSTOPS_OPTS="-n"$~[ -r "$CRDBASE/${model}cms" ] || case "$COLORMODE" in 1|crd) COLORMODE=10;; esac\n&~' \
		-i foo2qpdl-wrapper.in || die
	grep -q 'COLORMODE=10;; esac' foo2qpdl-wrapper.in || die

	# CUPS cannot open these two: the last block of options is there twice.
	sed -e '0,/^\*ParamCustomcayb/b' -e '/^\*OpenUI \*cayb/,/^\*ParamCustomcayb/d' \
		-i PPD/Samsung-CLP-{365,620}.ppd || die

	# The script only loads the firmware: no rules of others removed, no
	# printer open to everybody, one line in the log when there is no file.
	sed -e '/^rm -f /d' -e '/chmod 0666/d' -e '/run .\/getweb/d' -i hplj1000 || die

	default
}

src_compile() {
	MAKEOPTS=-j1 CC="$(tc-getCC)" default
}

src_install() {
	# ppd files are installed automagically. We have to create a directory
	# for them.
	dodir /usr/share/ppd

	emake DESTDIR="${D}" -j1 install

	# CUPS ignores a PPD that others than root can write.
	fperms -R u=rwX,go=rX /usr/share/ppd/foo2zjs

	# These printers forget their firmware when they are switched off.
	exeinto "$(get_udevdir)"
	doexe hplj1000
	local m
	for m in hplj{1005,1018,1020} hpljP{1005,1006,1007,1008,1505}; do
		dosym hplj1000 "$(get_udevdir)/${m}"
	done
	udev_dorules "${FILESDIR}"/70-foo2zjs.rules
	keepdir /usr/share/foo2{zjs,xqx}/firmware
}

pkg_postinst() {
	udev_reload
}

pkg_postrm() {
	udev_reload
}

src_test() {
	# see bug 419787
	: ;
}
