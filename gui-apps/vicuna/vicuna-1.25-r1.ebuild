# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Tool for uploading files to Wikimedia Commons and other Wikimedia projects"
HOMEPAGE="https://commons.wikimedia.org/wiki/Commons:Vicu%C3%B1aUploader"
SRC_URI="https://github.com/yarl/${PN}/releases/download/${PV}/${P}.tar"

S="${WORKDIR}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

# yoiCore: it needs Java to run, 11 at least
RDEPEND=">=virtual/jre-17:*"

src_prepare() {
	default

	# yoiCore: Java 17 and later refuse to let it save its settings without this
	sed -i 's|^DEFAULT_JVM_OPTS=""$|DEFAULT_JVM_OPTS="--add-opens=java.desktop/java.awt=ALL-UNNAMED"|' \
		${PN}/bin/${PN} || die
	grep -q '^DEFAULT_JVM_OPTS="--add-opens' ${PN}/bin/${PN} || die
}

src_install() {
	local apphome="/opt/${PN}"
	mkdir -p "${ED}/${apphome}"

	cp -r . "${ED}"/opt || die

	dosym ${apphome}/bin/vicuna /usr/bin/vicuna
}
