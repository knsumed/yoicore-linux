# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="OpenPGP public keys of yoiCore-linux (repository, binpkg and ISO signing)"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="public-domain"
SLOT="0"
KEYWORDS="amd64"

# The armored public key (master key + S-repo, S-pkg, S-iso subkeys) is
# exported by pipeline/keys/export-public.sh into files/ (architecture §9).
# PV is the export date; bump it whenever subkeys are rotated.
src_install() {
	local key="${FILESDIR}/yoicore-${PV}.asc"
	[[ -f ${key} ]] || die "missing ${key}: run pipeline/keys/export-public.sh"
	insinto /usr/share/openpgp-keys
	newins "${key}" yoicore.asc
}
