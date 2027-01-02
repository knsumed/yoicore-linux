# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual for MySQL database server"
SLOT="0/18"
KEYWORDS="amd64"
IUSE="+server static"

RDEPEND="
	|| (
		>=dev-db/mariadb-10.0[server?,static?]
		>=dev-db/mysql-${PV}[server?,static(-)?]
	)
"
