# Copyright 2022-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# path below node_modules @ version, from the package-lock.json of
#   npm install --package-lock-only --omit=dev vscode-langservers-extracted@4.10.0
NPM_DEPS=(
	@vscode/l10n@0.0.18
	boolbase@1.0.0
	core-js@3.52.0
	css-select@5.2.2
	css-what@6.2.2
	dom-serializer@2.0.0
	domelementtype@2.3.0
	domhandler@5.0.3
	domutils@3.2.2
	entities@4.5.0
	he@1.2.0
	jsonc-parser@3.3.1
	node-html-parser@6.1.13
	nth-check@2.1.1
	picomatch@2.3.2
	regenerator-runtime@0.13.11
	request-light@0.7.0
	semver@7.8.6
	typescript@4.9.5
	vscode-css-languageservice@6.3.10
	vscode-css-languageservice/node_modules/vscode-languageserver-types@3.17.5
	vscode-html-languageservice@5.6.2
	vscode-json-languageservice@5.7.2
	vscode-jsonrpc@9.0.3
	vscode-languageserver@10.1.2
	vscode-languageserver-protocol@3.18.4
	vscode-languageserver-protocol/node_modules/vscode-languageserver-types@3.18.4
	vscode-languageserver-textdocument@1.0.16
	vscode-languageserver-types@3.18.6
	vscode-markdown-languageservice@0.5.0
	vscode-nls@5.2.0
	vscode-uri@3.2.0
)

DESCRIPTION="HTML/CSS/JSON/ESLint/Markdown language servers extracted from vscode"
HOMEPAGE="https://github.com/hrsh7th/vscode-langservers-extracted"
SRC_URI="mirror://npm/${PN}/-/${P}.tgz"

# npm_dep PATH@VERSION: sets name, version and distfile
npm_dep() {
	name=${1%@*} version=${1##*@}
	name=${name##*node_modules/}
	distfile=${name#@}
	distfile=npm-${distfile/\//-}-${version}.tgz
}

for dep in "${NPM_DEPS[@]}"; do
	npm_dep "${dep}"
	SRC_URI+=" mirror://npm/${name}/-/${name##*/}-${version}.tgz -> ${distfile}"
done
unset dep name version distfile

S="${WORKDIR}/package"

LICENSE="Apache-2.0 BSD-2 ISC MIT MIT-with-advertising"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="net-libs/nodejs"

src_unpack() {
	unpack ${P}.tgz

	local dep name version distfile dir
	for dep in "${NPM_DEPS[@]}"; do
		npm_dep "${dep}"
		dir=${S}/node_modules/${dep%@*}
		mkdir -p "${dir}" || die
		tar -xf "${DISTDIR}/${distfile}" --strip-components=1 --no-same-owner -C "${dir}" || die
	done
}

src_install() {
	einstalldocs

	local bin dir=/usr/lib/node_modules/${PN}
	insinto "${dir}"
	doins -r .
	for bin in bin/*; do
		fperms +x "${dir}/${bin}"
		dosym -r "${dir}/${bin}" "/usr/${bin}"
	done
}
