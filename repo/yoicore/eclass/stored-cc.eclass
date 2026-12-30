# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: stored-cc.eclass
# @MAINTAINER:
# yoiCore-linux contributors
# @SUPPORTED_EAPIS: 8
# @BLURB: Language packages that do not remember Clang as the compiler of their users
# @DESCRIPTION:
# Python, Ruby, Perl and R store the compiler they were built with and call it
# for every extension in C.  Our packages are built with Clang, but a system
# has cc, c++ and ar (GCC, in the base system) and not always Clang.

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} not supported" ;;
esac

if [[ -z ${_STORED_CC_ECLASS} ]]; then
_STORED_CC_ECLASS=1

# @FUNCTION: stored-cc_replace
# @USAGE: <file> [...]
# @DESCRIPTION:
# Write cc, c++ and the plain names of ar, nm, strip... in the given installed
# text files, in place of the names of the LLVM programs.
stored-cc_replace() {
	# No path before the name: /usr/lib/clang/22 stays.
	local before='(^|[^[:alnum:]_/.-])' after='($|[^[:alnum:]_/.+-])'
	local tools='(ar|nm|ranlib|strip|objcopy|objdump|readelf)' f

	for f; do
		grep -Eq "${before}(clang|clang\+\+)${after}" "${f}" || die "no stored compiler in ${f}"
		sed -E -i \
			-e "s:${before}clang\+\+${after}:\1c++\2:g" \
			-e "s:${before}clang-cpp${after}:\1cc -E\2:g" \
			-e "s:${before}clang${after}:\1cc\2:g" \
			-e "s:${before}ld\.lld${after}:\1ld\2:g" \
			-e "s:${before}(/usr/lib/llvm/[0-9]+/bin/)?llvm-${tools}${after}:\1\3\4:g" \
			-e "s:${before}nm --no-llvm-bc${after}:\1nm\2:g" \
			"${f}" || die
		! grep -E "${before}(clang(\+\+|-cpp)?|ld\.lld|(/usr/lib/llvm/[0-9]+/bin/)?llvm-${tools})${after}" "${f}" ||
			die "${f} still names the LLVM programs"
	done
}

fi
