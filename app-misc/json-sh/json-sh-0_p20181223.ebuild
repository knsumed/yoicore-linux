# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="0d5e5c77365f63809bf6e77ef44a1f34b0e05840"

DESCRIPTION="JSON parser written in shell"
HOMEPAGE="https://github.com/dominictarr/JSON.sh"
SRC_URI="https://github.com/dominictarr/JSON.sh/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/JSON.sh-${COMMIT}"

LICENSE="|| ( MIT Apache-2.0 )"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
"

src_install() {
	dobin JSON.sh
	einstalldocs
}
