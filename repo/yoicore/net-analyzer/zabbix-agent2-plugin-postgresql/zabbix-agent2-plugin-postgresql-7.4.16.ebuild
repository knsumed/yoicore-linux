# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="PostgreSQL loadable plugin for Zabbix Agent 2"
HOMEPAGE="https://git.zabbix.com/projects/AP/repos/postgresql/browse"
SRC_URI="https://cdn.zabbix.com/zabbix-agent2-plugins/sources/postgresql/${P}.tar.gz"

inherit go-module

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="~net-analyzer/zabbix-${PV}[agent2]"
BDEPEND=">=dev-lang/go-1.25.12"
RDEPEND="${DEPEND}"

DOCS=( "README.md" )

src_install() {
	exeinto "/usr/libexec/zabbix-agent2-plugin"
	doexe zabbix-agent2-plugin-postgresql

	insinto /etc/zabbix/zabbix_agent2.d/plugins.d/
	doins postgresql.conf
}
