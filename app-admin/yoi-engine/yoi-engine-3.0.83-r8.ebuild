# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..15} )
SPHINX_PYTHON_COMPAT=( python3_{13..15} )
PYTHON_REQ_USE='bzip2(+),threads(+)'

inherit meson linux-info python-r1

DESCRIPTION="Runs the install scripts of packages for yoi; builds them on the build machine"
HOMEPAGE="https://wiki.gentoo.org/wiki/Project:Portage"

if [[ ${PV} == 9999 ]] ; then
	EGIT_REPO_URI="
		https://anongit.gentoo.org/git/proj/portage.git
		https://github.com/gentoo/portage.git
	"
	inherit git-r3
else
	MY_P=portage-${PV}
	SRC_URI="https://gitweb.gentoo.org/proj/portage.git/snapshot/${MY_P}.tar.bz2"
	S=${WORKDIR}/${MY_P}
	KEYWORDS="amd64"
fi

LICENSE="GPL-2"
SLOT="0"
IUSE="apidoc build doc gentoo-dev +ipc +native-extensions rsync-verify selinux test xattr"
REQUIRED_USE="
	${PYTHON_REQUIRED_USE}
	apidoc? ( || ( $(python_gen_useflags "${SPHINX_PYTHON_COMPAT[@]}") ) )
"
RESTRICT="!test? ( test )"

BDEPEND="
	${PYTHON_DEPS}
	>=app-arch/tar-1.27
	>=dev-build/meson-1.3.0-r1
	>=sys-apps/sed-4.0.5
	sys-devel/patch
	!build? ( $(python_gen_impl_dep 'ssl(+)') )
	apidoc? (
		$(python_gen_cond_dep '
			dev-python/sphinx[${PYTHON_USEDEP}]
			dev-python/sphinx-epytext[${PYTHON_USEDEP}]
		' "${SPHINX_PYTHON_COMPAT[@]}")
	)
	doc? (
		~app-text/docbook-xml-dtd-4.4
		app-text/xmlto
	)
	test? (
		dev-python/pytest-xdist[${PYTHON_USEDEP}]
		dev-vcs/git
	)
"
# Require sandbox-2.2 for bug #288863.
# For whirlpool hash, require python[ssl] (bug #425046).
RDEPEND="
	${PYTHON_DEPS}
	!sys-apps/portage
	>=app-arch/tar-1.27
	app-arch/zstd
	>=app-misc/pax-utils-0.1.17
	dev-lang/python-exec:2
	>=sys-apps/baselayout-2.9
	>=sys-apps/findutils-4.9
	!build? (
		>=app-admin/eselect-1.2
		>=app-shells/bash-5.3:0
		dev-util/debugedit
		>=sys-apps/sed-4.0.5
		rsync-verify? (
			app-alternatives/gpg[ssl(-)]
			>=app-portage/gemato-14.5[${PYTHON_USEDEP}]
		)
	)
	kernel_linux? (
		sys-apps/util-linux
		elibc_glibc? ( >=sys-apps/sandbox-2.2 )
		elibc_musl? ( >=sys-apps/sandbox-2.2 )
	)
	selinux? ( >=sys-libs/libselinux-2.0.94[python,${PYTHON_USEDEP}] )
	xattr? ( kernel_linux? (
		>=sys-apps/install-xattr-0.3
	) )
"
# coreutils-6.4 rdep is for date format in emerge-webrsync #164532
# NOTE: FEATURES=installsources requires debugedit and rsync
PDEPEND="
	!build? (
		>=net-misc/rsync-2.6.4
		>=sys-apps/coreutils-6.4
		>=sys-apps/file-5.44-r3
	)
"

PATCHES=(
	"${FILESDIR}"/0001-bintree-provide-an-empty-default-for-USER_PATCHES.patch
	"${FILESDIR}"/0001-config-restore-the-missing-warnings-import.patch
)

pkg_pretend() {
	local CONFIG_CHECK="~IPC_NS ~PID_NS ~NET_NS ~UTS_NS"

	check_extra_config
}

my_python_check_deps() {
	use apidoc || return 0
	python_has_version -b "dev-python/sphinx[${PYTHON_USEDEP}]" &&
		python_has_version -b "dev-python/sphinx-epytext[${PYTHON_USEDEP}]"
}

src_prepare() {
	default

	# yoiCore: the default names Gentoo's repository. Every emerge warned that
	# its directory is missing, and a sync would fetch it and mix it with ours.
	sed -e '/^\[gentoo\]/,$d' -e 's/^main-repo = .*/main-repo = yoicore/' -i cnf/repos.conf || die

	# yoiCore: scripts of packages call env-update and portageq (gcc-config).
	sed -i 's|^    settings\["PATH"\] = ":".join(path)$|    path.append("/usr/lib/yoi")\n&|' \
		lib/portage/package/ebuild/doebuild.py || die
	grep -q usr/lib/yoi lib/portage/package/ebuild/doebuild.py || die

	# yoiCore: the name of this package, which replaces itself with care, and
	# where yoi runs it, its state is not that of a package manager (C140).
	sed -e 's|^PORTAGE_PACKAGE_ATOM = .*|PORTAGE_PACKAGE_ATOM = "app-admin/yoi-engine"|' \
		-e 's|^PRIVATE_PATH = \(.*\)|PRIVATE_PATH = "var/lib/yoi/engine" if os.environ.get("PORTAGE_CONFIGROOT") == "/usr/share/yoicore/engine" else \1|' \
		-i lib/portage/const.py || die
	[[ $(grep -cE '^PORTAGE_PACKAGE_ATOM.*yoi-engine|^PRIVATE_PATH.*yoi/engine' lib/portage/const.py) == 2 ]] || die

	# yoiCore: our name for the file, and the old one goes.
	sed -e 's/10-gentoo-env/10-yoicore-env/' \
		-e 's|^    os.makedirs(systemd_environment_dir.*|&\n    old = os.path.join(systemd_environment_dir, "10-gentoo-env.conf")\n    if os.path.exists(old):\n        os.unlink(old)|' \
		-i lib/portage/util/env_update.py || die
	grep -q 'os.unlink(old)' lib/portage/util/env_update.py || die

	# yoiCore: the messages of packages speak of yoi, not of another distribution.
	cat "${FILESDIR}"/yoi-messages.sh >> bin/isolated-functions.sh || die
	sed -i 's/^\techo -e "$@" | while read -r ; do$/\techo -e "$@" | __yoi_messages | while read -r ; do/' \
		bin/isolated-functions.sh || die
	[[ $(grep -c '| __yoi_messages |' bin/isolated-functions.sh) == 6 ]] || die

	if use prefix-guest; then
		sed -e "s|^\(main-repo = \).*|\\1gentoo_prefix|" \
			-e "s|^\\[gentoo\\]|[gentoo_prefix]|" \
			-e "s|^\(sync-uri = \).*|\\1rsync://rsync.prefix.bitzolder.nl/gentoo-portage-prefix|" \
			-i cnf/repos.conf || die "sed failed"
	fi
}

src_configure() {
	local code_only=false
	python_foreach_impl my_src_configure
	[[ ${code_only} == false ]] && die "Documentation and additional configuration aren't getting built as expected"
}

my_src_configure() {
	local emesonargs=(
		-Deprefix="${EPREFIX}"
		-Dportage-bindir="${EPREFIX}/usr/lib/portage/${EPYTHON}"
		-Ddocdir="${EPREFIX}/usr/share/doc/${PF}"
		$(meson_use doc)
		$(meson_use apidoc)
		$(meson_use gentoo-dev)
		$(meson_use ipc)
		$(meson_use xattr)
	)

	if use native-extensions && [[ "${EPYTHON}" != pypy3* ]] ; then
		emesonargs+=( -Dnative-extensions=true )
	else
		emesonargs+=( -Dnative-extensions=false )
	fi

	if use build; then
		emesonargs+=( -Drsync-verify=false )
	else
		emesonargs+=( $(meson_use rsync-verify) )
	fi

	if [[ "${code_only}" == "false" ]] && my_python_check_deps; then
		emesonargs+=( -Dcode-only=false )
		code_only=true
	else
		emesonargs+=( -Dcode-only=true )
	fi

	meson_src_configure
}

src_compile() {
	python_foreach_impl meson_src_compile
}

src_test() {
	local EPYTEST_XDIST=1
	local -x PYTEST_DISABLE_PLUGIN_AUTOLOAD=1
	python_foreach_impl epytest
}

src_install() {
	python_foreach_impl my_src_install

	local scripts
	mapfile -t scripts < <(awk '/^#!.*python/ {print FILENAME} {nextfile}' "${ED}"/usr/{bin,sbin}/* || die)
	python_replicate_script "${scripts[@]}"

	# yoiCore: yoi is the only package manager; this one is its engine (C101).
	# bootstrap/lib.sh has this directory in PATH.
	dodir /usr/lib/yoi
	mv "${ED}"/usr/{bin,sbin}/* "${ED}"/usr/lib/yoi/ || die
	rmdir "${ED}"/usr/{bin,sbin} || die
	find "${ED}"/usr/lib/yoi -type l -exec ln -sfn ../python-exec/python-exec2 {} \; || die
	rm -rf "${ED}"/usr/share/{man,bash-completion} || die
	# yoi updates the desktop caches after the last package: this would warn before.
	# An empty file and not none: the caller reports an error for an empty directory.
	local check
	for check in "${ED}"/usr/lib/portage/*/postinst-qa-check.d/50xdg-utils; do
		: > "${check}" || die
	done
	[[ -f ${check} ]] || die
	# For the logs of builds: there are none here.
	rm -r "${ED}"/etc/logrotate.d || die
}

my_src_install() {
	local pydirs=(
		"${D}$(python_get_sitedir)"
		"${ED}/usr/lib/portage/${EPYTHON}"
	)

	meson_src_install
	python_fix_shebang "${pydirs[@]}"
	python_optimize "${pydirs[@]}"
}

pkg_preinst() {
	# yoiCore: the yoi that installs this version may still look for the two
	# commands it uses where they were.  The next `yoi update` removes these.
	local cmd
	for cmd in bin/ebuild sbin/env-update; do
		[[ -L ${EROOT}/usr/${cmd} ]] || continue
		cat > "${T}/cmd" <<-EOF || die
			#!/bin/sh
			# Until the next yoi update.
			exec /usr/lib/python-exec/${EPYTHON:-python3.14}/${cmd#*/} "\$@"
		EOF
		chmod 755 "${T}/cmd" && mv -T "${T}/cmd" "${EROOT}/usr/${cmd}" || die
	done

	if ! use build && [[ -z ${ROOT} ]]; then
		python_setup
		local sitedir=$(python_get_sitedir)
		[[ -d ${D}${sitedir} ]] || die "${D}${sitedir}: No such directory"
		env -u DISTDIR \
			-u PORTAGE_OVERRIDE_EPREFIX \
			-u PORTAGE_REPOSITORIES \
			-u PORTDIR \
			-u PORTDIR_OVERLAY \
			PYTHONPATH="${D}${sitedir}${PYTHONPATH:+:${PYTHONPATH}}" \
			ED="${ED}" \
			"${PYTHON}" -m portage._compat_upgrade.default_locations || die

		env -u BINPKG_COMPRESS -u PORTAGE_REPOSITORIES \
			PYTHONPATH="${D}${sitedir}${PYTHONPATH:+:${PYTHONPATH}}" \
			ED="${ED}" \
			"${PYTHON}" -m portage._compat_upgrade.binpkg_compression || die

		env -u FEATURES -u PORTAGE_REPOSITORIES \
			PYTHONPATH="${D}${sitedir}${PYTHONPATH:+:${PYTHONPATH}}" \
			ED="${ED}" \
			"${PYTHON}" -m portage._compat_upgrade.binpkg_multi_instance || die

		env -u BINPKG_FORMAT \
			PYTHONPATH="${D}${sitedir}${PYTHONPATH:+:${PYTHONPATH}}" \
			ED="${ED}" \
			"${PYTHON}" -m portage._compat_upgrade.binpkg_format || die
	fi
}
