# Packages that write their compiler down and call it for their users (tclConfig.sh,
# mkoctfile, mpicc, csc...).  They are built with the LLVM toolchain as every other one,
# but under names that a system without Clang has too: cc, c++, ar...
if [[ ${EBUILD_PHASE} == @(prepare|configure|compile|test|install) ]]; then
	if [[ ! -d ${T}/cc-names ]]; then
		mkdir "${T}/cc-names" || die
		for _name in cc=clang c++=clang++ cpp=clang-cpp ld=ld.lld ar=llvm-ar nm=llvm-nm ranlib=llvm-ranlib \
			strip=llvm-strip objcopy=llvm-objcopy objdump=llvm-objdump readelf=llvm-readelf; do
			printf '#!/bin/sh\nexec %s "$@"\n' "${_name#*=}" > "${T}/cc-names/${_name%%=*}" || die
			chmod +x "${T}/cc-names/${_name%%=*}" || die
		done
		unset _name
		# Only once: an ebuild may export its own ones for the later phases.
		export CC=cc CXX=c++ CPP=cpp LD=ld AR=ar NM=nm RANLIB=ranlib STRIP=strip
		export OBJCOPY=objcopy OBJDUMP=objdump READELF=readelf
	fi
	[[ ${PATH} == "${T}/cc-names:"* ]] || export PATH="${T}/cc-names:${PATH}"

	# CMake and some configure scripts write the whole path.
	post_src_install() {
		grep -rlIZ "${T}/cc-names/" "${ED}" | xargs -0 -r sed -i "s:${T}/cc-names/::g" || die
		! grep -rl "${T}/cc-names/" "${ED}" || ewarn "These programs keep the path of the build's compiler."
	}
fi
