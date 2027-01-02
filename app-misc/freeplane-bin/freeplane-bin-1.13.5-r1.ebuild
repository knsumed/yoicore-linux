# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

DESCRIPTION="Mind maps to think, to share information and to get things done"
HOMEPAGE="https://www.freeplane.org/"
SRC_URI="https://github.com/freeplane/freeplane/releases/download/release-${PV}/freeplane_bin-${PV}.zip"
S="${WORKDIR}/freeplane-${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="strip"

# It does not start with Java 24 and later, which have no security manager
RDEPEND="
	virtual/jre:21
	x11-libs/gtk+:3
"
BDEPEND="app-arch/unzip"

QA_PREBUILT="*"

src_prepare() {
	default
	rm *.{exe,bat,dll,l4j.ini} libflatlaf-linux-arm64.so || die
}

src_install() {
	insinto /opt/freeplane
	doins -r .
	fperms +x /opt/freeplane/freeplane.sh

	newbin - freeplane <<-'EOF'
		#!/bin/sh
		# Freeplane needs Java 21, which may not be the default one
		if [ -z "${FREEPLANE_JAVA_HOME}" ]; then
			for dir in /usr/lib*/jvm/*-21 /opt/*-21; do
				if [ -x "${dir}/bin/java" ]; then
					export FREEPLANE_JAVA_HOME="${dir}"
					break
				fi
			done
		fi
		exec /opt/freeplane/freeplane.sh "$@"
	EOF

	newicon -s 256 freeplane256.png freeplane.png
	newicon -s scalable freeplane.svg freeplane.svg
	make_desktop_entry --eapi9 freeplane -a "%F" -n Freeplane -i freeplane \
		-c "Office;Education;" -C "Make mind maps" \
		-e "MimeType=application/x-freeplane;application/x-freemind;"
}
