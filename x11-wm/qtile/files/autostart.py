

# yoiCore: start the programs of /etc/xdg/autostart (sound, network, passwords).
# On X11 the session script did it before Qtile.
@hook.subscribe.startup_once
def xdg_autostart():
    if qtile.core.name == "wayland":
        qtile.spawn(
            "dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP;"
            " exec dex --autostart --environment qtile",
            shell=True,
        )
