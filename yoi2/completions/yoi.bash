# bash completion of yoi

_yoi() {
	local cur=${COMP_WORDS[COMP_CWORD]} prev=${COMP_WORDS[COMP_CWORD - 1]} cmd= words= w i
	case ${prev} in
		--root) compopt -o filenames; mapfile -t COMPREPLY < <(compgen -d -- "${cur}"); return ;;
		--jobs) return ;;
	esac
	for ((i = 1; i < COMP_CWORD; i++)); do
		w=${COMP_WORDS[i]}
		case ${w} in
			--root | --jobs) ((i++)) ;;
			-*) ;;
			*) cmd=${w}; break ;;
		esac
	done
	if [[ ${cur} == -* ]]; then
		words="--root --yes --dry-run --download-only --unneeded --reinstall --force --jobs --unverified --no-scripts --time --help --version"
	else
		case ${cmd} in
			"") words="update install remove search info list files owner configure check unneeded hold unhold rollback clean refresh help" ;;
			install | info)
				words=$(sed -n 's/^CPV: [^/]*\/\(.*\)/\1/p' /var/cache/yoi/Packages*[0-9s] 2>/dev/null | sed -E 's/-[0-9][^-]*(-r[0-9]+)?$//' | sort -u)
				[[ ${cmd} == install ]] && words+=" $(cd /usr/share/yoicore/repo/sets 2>/dev/null && printf '@%s ' *)" ;;
			remove | files | check | hold)
				words=$(cd /var/db/pkg 2>/dev/null && printf '%s\n' */* | sed -E 's/^[^/]*\///; s/-[0-9][^-]*(-r[0-9]+)?$//' | sort -u)
				[[ ${cmd} == remove ]] && words+=" $(cat /var/lib/yoi/world_sets 2>/dev/null)" ;;
			unhold) words=$(yoi hold 2>/dev/null) ;;
			configure) words="mariadb postgresql waydroid" ;;
			owner) compopt -o filenames; mapfile -t COMPREPLY < <(compgen -f -- "${cur}"); return ;;
		esac
	fi
	# bash cuts words at "@": what it replaces is only the part after it.
	[[ ${prev} == @ ]] && { cur=@${cur}; mapfile -t COMPREPLY < <(compgen -W "${words}" -- "${cur}"); COMPREPLY=("${COMPREPLY[@]#@}"); return; }
	mapfile -t COMPREPLY < <(compgen -W "${words}" -- "${cur}")
}
complete -F _yoi yoi
