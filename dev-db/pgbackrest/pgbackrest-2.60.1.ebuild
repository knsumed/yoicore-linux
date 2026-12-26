# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit meson python-any-r1

DESCRIPTION="Reliable PostgreSQL backup and restore"
HOMEPAGE="https://github.com/pgbackrest/pgbackrest"
SRC_URI="
	https://github.com/pgbackrest/pgbackrest/archive/refs/tags/release/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/pgbackrest-release-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/bzip2:=
	app-arch/lz4:=
	app-arch/zstd:=
	dev-db/postgresql:=
	dev-libs/libxml2
	dev-libs/libyaml
	dev-libs/openssl:=
	net-libs/libssh2
	sys-libs/libunwind:=
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(python_gen_any_dep '
		dev-python/pyyaml[${PYTHON_USEDEP}]
	')
	virtual/pkgconfig
"

python_check_deps() {
	python_has_version "dev-python/pyyaml[${PYTHON_USEDEP}]"
}
