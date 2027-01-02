# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit perl-module

DESCRIPTION="Watt's Up Monitoring Daemon"
HOMEPAGE="https://dev.gentoo.org/~robbat2/wattsup-daemon/"
SRC_URI="https://dev.gentoo.org/~robbat2/wattsup-daemon/${P}.tar.gz"

SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-perl/Device-SerialPort
	dev-perl/Time-TAI64
"
RDEPEND="${BDEPEND}"

PATCHES=( "${FILESDIR}/${P}-openrc.patch" )

mydoc="AUTHORS doc/wattsup_spec_v442.txt"

src_prepare() {
	perl-module_src_prepare
	# yoiCore: with -T it dies on its own options.
	grep -rl "perl -wT" . | xargs sed -i -e "s:perl -wT:perl -w:" || die
}

src_install() {
	perl-module_src_install
	newinitd gentoo/wattsup-daemon.initd wattsup-daemon
	newconfd gentoo/wattsup-daemon.confd wattsup-daemon
}
