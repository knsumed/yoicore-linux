# yoiCore: programs that a user installs for himself (pipx, uv, pip --user).
# Also before the directory exists: the first program would not be found.
case ":${PATH}:" in
*:"${HOME-}/.local/bin":*) ;;
*) [ -z "${HOME-}" ] || export PATH="${HOME}/.local/bin:${PATH}" ;;
esac
