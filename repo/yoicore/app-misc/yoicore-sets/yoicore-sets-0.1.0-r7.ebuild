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
	# Where the packages come from. Until -r7 no package had this file, so no
	# update could add a release to it.
	insinto /etc/portage/binrepos.conf
	doins ../../config/client/etc/portage/binrepos.conf/yoicore.conf
	dosym -r /usr/share/yoicore/repo/profiles/yoicore/amd64 /usr/share/yoicore/engine/etc/portage/make.profile
}
