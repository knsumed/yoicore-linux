# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="OpenPGP public keys of yoiCore-linux (repository, binpkg and ISO signing)"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
S="${WORKDIR}"

LICENSE="public-domain"
SLOT="0"
KEYWORDS="amd64"

# pkg_postinst makes a keyring with gpg.
IDEPEND="app-crypt/gnupg"

# The armored public key (master key + S-repo, S-pkg, S-iso subkeys) is
# exported by pipeline/keys/export-public.sh into files/ (architecture §9).
# PV is the export date; bump it whenever subkeys are rotated.
src_install() {
	local key="${FILESDIR}/yoicore-${PV}.asc"
	[[ -f ${key} ]] || die "missing ${key}: run pipeline/keys/export-public.sh"
	insinto /usr/share/openpgp-keys
	newins "${key}" yoicore.asc
}

# For the installer, which checks the system image against it (yoi reads the
# key itself). Same layout as pipeline/keys/init-verify-keyring.sh: public key
# only, ultimate ownertrust, fresh trustdb, world-readable.
pkg_postinst() {
	local dir="${EROOT}/etc/yoi/gnupg" tmp fpr
	mkdir -p "${dir%/*}" || die
	tmp=$(mktemp -d "${dir}.new.XXXXXX") || die
	gpg --homedir "${tmp}" --batch --quiet --no-tty \
		--import "${EROOT}/usr/share/openpgp-keys/yoicore.asc" || die
	for fpr in $(gpg --homedir "${tmp}" --batch --no-tty --with-colons --list-keys |
		awk -F: '$1=="pub"{want=1; next} $1=="fpr" && want {print $10; want=0}'); do
		echo "${fpr}:6:" | gpg --homedir "${tmp}" --batch --quiet --no-tty --import-ownertrust || die
	done
	gpg --homedir "${tmp}" --batch --quiet --no-tty --check-trustdb 2>/dev/null
	gpgconf --homedir "${tmp}" --kill all 2>/dev/null
	chmod 0755 "${tmp}" && chmod -R a+rX "${tmp}" || die
	rm -rf "${dir}" && mv "${tmp}" "${dir}" || die
	elog "Verification keyring ready in ${dir}"
}
