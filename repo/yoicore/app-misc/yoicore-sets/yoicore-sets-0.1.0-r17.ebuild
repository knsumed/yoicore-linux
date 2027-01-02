# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="The sets of yoiCore-linux (yoi install @name) and its base system"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
# Same source archive as app-admin/yoi (`make dist`, `make manifest`): a change
# of repo/yoicore/{sets,profiles} or config/client's binrepos.conf needs a new revision here (C101).
SRC_URI="https://forge.yoicore.invalid/yoicore/yoicore-linux/archive/v${PV}.tar.gz -> yoicore-linux-${PV}.tar.gz"
S="${WORKDIR}/yoicore-linux-${PV}/repo/yoicore"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror"
# Of the base system since -r1: installed systems get it with the update.
RDEPEND="app-alternatives/awk"

src_install() {
	insinto /usr/share/yoicore/repo
	doins -r sets
	insinto /usr/share/yoicore/repo/metadata
	doins metadata/layout.conf
	insinto /usr/share/yoicore/repo/profiles
	doins -r profiles/{arch.list,categories,moves,profiles.desc,repo_name,yoicore}

	# What runs the install scripts for yoi reads these settings.
	insinto /usr/share/yoicore/engine/etc/portage
	newins - repos.conf <<-EOF
		[DEFAULT]
		main-repo = yoicore

		[yoicore]
		location = ${EPREFIX}/usr/share/yoicore/repo
		auto-sync = no
	EOF
	# No account of its own, no logs, and its work next to that of yoi (C140).
	newins - make.conf <<-EOF
		PORTAGE_USERNAME="root"
		PORTAGE_GRPNAME="root"
		PORTAGE_TMPDIR="${EPREFIX}/var/cache/yoi"
		PORTAGE_ELOG_SYSTEM="echo"
	EOF
	# Where the packages come from. Until -r7 no package had this file, so no
	# update could add a release to it.
	insinto /etc/yoi/binrepos.conf
	doins ../../config/client/etc/portage/binrepos.conf/yoicore.conf
	dosym -r /usr/share/yoicore/repo/profiles/yoicore/amd64 /usr/share/yoicore/engine/etc/portage/make.profile
}

# Until -r12 the file was in /etc/portage. The yoi that installs this version
# may know only that place: it stays there, and the next update removes it (C140).
pkg_preinst() {
	local new=etc/yoi/binrepos.conf/yoicore.conf
	local old=${EROOT}/etc/portage/binrepos.conf/yoicore.conf
	[[ -f ${old} && ! -e ${EROOT}/${new} ]] || return 0
	# Lines that ours does not have are the user's; an older list has fewer.
	local from=${ED}/${new}
	if grep -qvxFf "${from}" "${old}"; then
		mkdir -p "${EROOT}/${new%/*}" && cp -p "${old}" "${EROOT}/${new}" || die
		from=${old}
	fi
	# With this line it is a changed file: it does not go with the old version.
	{ cat "${from}" && echo "# Moved to /etc/yoi: the next yoi update removes this file."; } > "${old}.new" &&
		mv "${old}.new" "${old}" || die
}
