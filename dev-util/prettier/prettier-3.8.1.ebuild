# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Opinionated code formatter for JavaScript, CSS, HTML, Markdown and more"
HOMEPAGE="https://prettier.io"
SRC_URI="
	https://registry.npmjs.org/prettier/-/prettier-${PV}.tgz
"
S="${WORKDIR}/package"

LICENSE="MIT Apache-2.0 BSD BSD-2 ISC"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	net-libs/nodejs
"

src_install() {
	# the package of the npm registry: JavaScript that upstream has bundled, no build
	insinto /usr/lib/node_modules/prettier
	doins -r .
	fperms +x /usr/lib/node_modules/prettier/bin/prettier.cjs
	dosym ../lib/node_modules/prettier/bin/prettier.cjs /usr/bin/prettier
}
