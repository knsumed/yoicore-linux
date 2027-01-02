# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: ukui.eclass
# @MAINTAINER:
# yoiCore maintainers
# @SUPPORTED_EAPIS: 8
# @BLURB: common parts of the UKUI desktop components
# @DESCRIPTION:
# The components are developed at gitee.com/openkylin; Debian publishes their
# release archives.  They are written for a multiarch system with systemd: this
# eclass sets the paths, uses elogind, and installs the files that the upstream
# build leaves to debian/*.install.

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} not supported" ;;
esac

if [[ -z ${_UKUI_ECLASS} ]]; then
_UKUI_ECLASS=1

inherit cmake flag-o-matic gnome2-utils qmake-utils toolchain-funcs xdg

# @ECLASS_VARIABLE: UKUI_DEB
# @PRE_INHERIT
# @DESCRIPTION:
# Debian revision of the release.
: "${UKUI_DEB:=1}"

# @ECLASS_VARIABLE: UKUI_ORIG
# @PRE_INHERIT
# @DESCRIPTION:
# Compression of the release archive.
: "${UKUI_ORIG:=tar.gz}"

# @ECLASS_VARIABLE: UKUI_BUILD
# @PRE_INHERIT
# @DESCRIPTION:
# Build system: cmake, qmake or none.
: "${UKUI_BUILD:=cmake}"

if [[ ${PN} == lib* ]]; then
	_UKUI_POOL="pool/main/${PN:0:4}/${PN}"
else
	_UKUI_POOL="pool/main/${PN:0:1}/${PN}"
fi
HOMEPAGE="https://gitee.com/openkylin/${PN}"
for _ukui_file in "${PN}_${PV}.orig.${UKUI_ORIG}" "${PN}_${PV}-${UKUI_DEB}.debian.tar.xz"; do
	SRC_URI+="
		mirror://debian/${_UKUI_POOL}/${_ukui_file}
		https://snapshot.debian.org/archive/debian/20261223T000000Z/${_UKUI_POOL}/${_ukui_file}
	"
done
unset _ukui_file _UKUI_POOL

SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-util/glib-utils
	virtual/pkgconfig
"
[[ ${UKUI_BUILD} != none ]] && BDEPEND+=" dev-qt/qttools:6[linguist] "

# @FUNCTION: ukui_src_prepare
# @DESCRIPTION:
# Apply the patches of Debian and of the ebuild, then set paths and elogind.
ukui_src_prepare() {
	local patch
	if [[ -f ${WORKDIR}/debian/patches/series ]]; then
		while read -r patch; do
			[[ -z ${patch} || ${patch} == \#* ]] || eapply "${WORKDIR}/debian/patches/${patch}"
		done < "${WORKDIR}/debian/patches/series"
	fi

	find "${S}" -type f \( -name CMakeLists.txt -o -name '*.cmake' -o -name '*.cmake.in' \
		-o -name '*.pro' -o -name '*.pri' -o -name '*.pc' -o -name '*.pc.in' \) \
		-exec sed -i -E \
			-e 's:/usr/(lib|include)/\$\{CMAKE_LIBRARY_ARCHITECTURE\}:/usr/\1:g' \
			-e 's:/usr/(lib|include)/(x86_64|\$\$QMAKE_HOST\.arch)-linux-gnu:/usr/\1:g' \
			-e 's:libsystemd:libelogind:g' \
			-e 's:-lsystemd\>:-lelogind:g' \
			-e '/target_link_libraries|find_library/s:([( ])systemd([ )]):\1elogind\2:g' \
			{} + || die
	# GCC accepts a copy capture next to [=], Clang does not
	find "${S}" -type f -name '*.cpp' \
		-exec sed -i -E '/\[=,[^]]*this/!s/\[=, *[[:alnum:]_, ]+\]/[=]/g' {} + || die

	if [[ ${UKUI_BUILD} == cmake ]]; then
		cmake_src_prepare
	else
		default
	fi
}

ukui_src_configure() {
	# <systemd/sd-*.h> of elogind; lrelease is called by name
	append-cppflags "-I${ESYSROOT}/usr/include/elogind"
	# written for GCC, which only warns about it
	append-cxxflags -Wno-c++11-narrowing
	export PATH="$(qt6_get_bindir):${PATH}"

	case ${UKUI_BUILD} in
		cmake)
			local mycmakeargs=( -DCMAKE_INSTALL_SYSCONFDIR="${EPREFIX}/etc" "${mycmakeargs[@]}" )
			cmake_src_configure
			;;
		qmake) append-cxxflags "-I${ESYSROOT}/usr/include/elogind"; eqmake6 PREFIX="${EPREFIX}/usr" "${myqmakeargs[@]}" ;;
	esac
}

ukui_src_compile() {
	export PATH="$(qt6_get_bindir):${PATH}"
	case ${UKUI_BUILD} in
		cmake) cmake_src_compile ;;
		qmake) emake ;;
	esac
}

# @FUNCTION: ukui_dh_install
# @DESCRIPTION:
# Install what debian/*.install takes from the sources and not from the image.
ukui_dh_install() {
	local list src dest path
	for list in "${WORKDIR}"/debian/*.install; do
		while read -r src dest; do
			src=${src#/} dest=${dest#/}
			[[ -z ${src} || ${src} == \#* || ${src} == usr/* || ${src} == etc/* ]] && continue
			[[ -z ${dest} || ${src}${dest} == *systemd* || ${dest} == *dist-packages* ]] && continue
			for path in {"${S}","${WORKDIR}","${BUILD_DIR:-${S}}"}/${src}; do
				[[ -e ${path} ]] || continue
				mkdir -p "${ED}/${dest}" || die
				cp -a "${path}" "${ED}/${dest}" || die
			done
		done < "${list}"
	done
}

# @FUNCTION: ukui_dbus_service
# @USAGE: <bus name> <program>
# @DESCRIPTION:
# Let the system bus start a service that upstream starts with a systemd unit.
ukui_dbus_service() {
	insinto /usr/share/dbus-1/system-services
	newins - "${1}.service" <<-EOF
		[D-BUS Service]
		Name=${1}
		Exec=${2}
		User=root
	EOF
}

ukui_src_install() {
	export PATH="$(qt6_get_bindir):${PATH}"
	case ${UKUI_BUILD} in
		cmake) cmake_src_install ;;
		qmake) emake INSTALL_ROOT="${D}" install; einstalldocs ;;
	esac
	ukui_dh_install
	# exported symbols of Qt are protected: a program that sees "export" in a
	# header of another library cannot link with it
	if [[ -d ${ED}/usr/include ]]; then
		find "${ED}"/usr/include -type f -exec sed -i 's/\<Q_DECL_EXPORT\>/Q_DECL_IMPORT/' {} + || die
	fi
	if [[ -d ${ED}/etc/pam.d ]]; then
		sed -i 's/^@include common-auth/auth include system-auth\naccount include system-auth/' "${ED}"/etc/pam.d/* || die
	fi
	rm -rf "${ED}"/usr/lib/systemd "${ED}"/etc/systemd || die
	find "${ED}" -name '*.la' -delete || die
}

ukui_pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
	# the settings of /etc/kylin-config, which a systemd unit compiles at each start
	if [[ -z ${ROOT} && -x ${EROOT}/usr/bin/conf2-compile && -d ${EROOT}/etc/kylin-config ]]; then
		"${EROOT}"/usr/bin/conf2-compile > /dev/null || ewarn "conf2-compile failed: UKUI uses its built-in settings"
	fi
}

ukui_pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}

fi

EXPORT_FUNCTIONS src_prepare src_configure src_compile src_install pkg_postinst pkg_postrm
