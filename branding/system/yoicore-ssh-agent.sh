# yoiCore: an SSH agent for the graphical session, one per user, so that the
# passphrase of a key is typed once. GNOME, MATE and KDE Plasma start their own.
case "${XDG_SESSION_TYPE-}:${XDG_CURRENT_DESKTOP-}" in
*:*GNOME* | *:*MATE* | *:*KDE*) ;;
x11:* | wayland:*)
	if [ -z "${SSH_AUTH_SOCK-}" ] && [ -n "${XDG_RUNTIME_DIR-}" ] && [ "$(id -u)" -ge 1000 ] &&
		command -v ssh-agent >/dev/null; then
		if [ ! -S "${XDG_RUNTIME_DIR}/ssh-agent.sock" ]; then
			# The socket goes with the last session, the agent of that time may still run.
			# KILL: with TERM it would remove the socket of the new agent while it ends.
			pkill -KILL -u "$(id -u)" -xf "ssh-agent -a ${XDG_RUNTIME_DIR}/ssh-agent.sock"
			ssh-agent -a "${XDG_RUNTIME_DIR}/ssh-agent.sock" >/dev/null
		fi
		[ ! -S "${XDG_RUNTIME_DIR}/ssh-agent.sock" ] || export SSH_AUTH_SOCK="${XDG_RUNTIME_DIR}/ssh-agent.sock"
	fi
	;;
esac
