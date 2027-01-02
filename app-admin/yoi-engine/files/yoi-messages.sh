
# yoiCore: what the scripts of packages tell the user (C104).  Their texts come
# from another distribution: lines about it are left out, and a command that is
# not in PATH here becomes the one of yoi.  Where yoi runs the scripts, lines
# about the engine go too (C140): the build machine needs them.
__yoi_messages() {
	local flags rest
	while IFS= read -r; do
		[[ ${REPLY,,} != *gentoo* ]] || continue
		[[ ${REPLY,,} != *portage* || ${PORTAGE_CONFIGROOT} != */yoicore/engine* ]] || continue
		if [[ ${REPLY} =~ ^((.*[^[:alnum:]/_-])?)emerge\ +((-[^ ]+\ +)*)(.*)$ ]]; then
			flags=" ${BASH_REMATCH[3]}" rest=${BASH_REMATCH[5]}
			case ${flags} in
				*" --config "*) flags=configure rest=${rest/#=} rest=${rest/#\'=/\'} rest=${rest/#\"=/\"} ;;
				*" -"[a-zA-Z]"C "* | *" -C"* | *" --unmerge "* | *" --deselect "* | *" --depclean "*) flags=remove ;;
				*) flags=install ;;
			esac
			REPLY="${BASH_REMATCH[1]}yoi ${flags} ${rest}"
		fi
		printf '%s\n' "${REPLY}"
	done
}
