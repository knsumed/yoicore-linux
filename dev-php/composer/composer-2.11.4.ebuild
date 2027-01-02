# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Dependency manager for PHP"
HOMEPAGE="https://getcomposer.org"
SRC_URI="
	https://getcomposer.org/download/${PV}/composer.phar -> ${P}.phar
"
S="${WORKDIR}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-arch/unzip
	dev-lang/php:*[cli,curl,phar,ssl,unicode,zip]
"

src_unpack() { :; }

src_install() {
	newbin "${DISTDIR}/${P}.phar" composer
}
