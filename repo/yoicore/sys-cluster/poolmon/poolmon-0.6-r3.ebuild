# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Director mailserver pool monitoring script for Dovecot"
HOMEPAGE="https://github.com/brandond/poolmon"
SRC_URI="https://github.com/brandond/${PN}/archive/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-perl/IO-Socket-INET6
	dev-perl/IO-Socket-SSL
	net-mail/dovecot
	"

src_prepare() {
	default
	# yoiCore: its signal handlers removed the pid file and went on; END removes it too
	sed -i "/SIG{'\(INT\|QUIT\|TERM\)'}/,/};/s/remove_pidfile();/exit(0);/" poolmon || die
}

src_install() {
	dobin poolmon
	dodoc README
	newinitd "${FILESDIR}"/poolmon.init poolmon
	newconfd "${FILESDIR}"/poolmon.conf poolmon
	insinto /etc/logrotate.d/
	newins "${FILESDIR}"/poolmon.logrotate poolmon
}
