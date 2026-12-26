# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual for system loggers"

SLOT="0"
KEYWORDS="amd64"
IUSE="systemd"

RDEPEND="
	systemd? ( >=sys-apps/systemd-38 )
	!systemd? ( || (
		app-admin/metalog
		app-admin/rsyslog
		app-admin/socklog
		app-admin/sysklogd
		app-admin/syslog-ng
		net-misc/inetutils[syslogd]
		sys-apps/busybox[syslog]
	) )
"
