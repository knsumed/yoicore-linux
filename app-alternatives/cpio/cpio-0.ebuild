# Copyright 2022-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

ALTERNATIVES=(
	"gnu:>=app-arch/cpio-2.13-r4"
	libarchive:app-arch/libarchive
)

inherit app-alternatives

DESCRIPTION="CPIO symlink"
KEYWORDS="amd64"
IUSE="split-usr"

RDEPEND="
	!<app-arch/cpio-2.13-r4
"

src_install() {
	local usr_prefix=
	use split-usr && usr_prefix=../usr/bin/

	case $(get_alternative) in
		gnu)
			dosym gcpio /bin/cpio
			newman - cpio.1 <<<".so gcpio.1"
			;;
		libarchive)
			dosym "${usr_prefix}bsdcpio" /bin/cpio
			newman - cpio.1 <<<".so bsdcpio.1"
			;;
	esac
}
