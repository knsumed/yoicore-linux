# yoiCore-linux user guide

State of 2026-12-23. yoiCore-linux is a prototype: read the
[status](../README.md#status-2026-12-23) first. What has never been tried on a
running system is marked **(not tested)**.

- [Installing](#installing)
- [Packages](#packages)
- [Updating](#updating)
- [Choosing a desktop](#choosing-a-desktop)
- [Network](#network)
- [Graphics drivers and firmware](#graphics-drivers-and-firmware)
- [Services](#services)
- [Going back](#going-back)
- [Troubleshooting](#troubleshooting)

## Installing

Download, check and boot the ISO as shown in the [README](../README.md#try-it).
A cable works by itself; [Wi-Fi](#wi-fi-during-the-installation) is the first
entry of the menu. The boot menu has two
entries, the installer and a shell without it. The live system logs in as root
without a password; the installed one does not.

The installer is one menu. Move with the arrows, open an entry with Enter,
search a list with `/`. Entries marked `*` are required.

| Entry | Default | Notes |
|---|---|---|
| Keyboard layout, Language, Timezone | `us`, `en_US.UTF-8`, `UTC` | the layout is for the installer itself, and for the text console and the desktop of the installed system; advina's login screen uses the US one |
| Disk `*` | the only disk, if there is one | 16 GiB or more. **Everything on it is erased** |
| Filesystem | btrfs | can [go back](#going-back) after a bad update; ext4 cannot |
| Bootloader | GRUB, for the firmware detected | |
| Hostname | `yoicore` | |
| Root password | locked | you administer with `sudo` |
| User account `*` | | member of `wheel`, which may use `sudo` |
| SSH server | disabled | |
| Desktop | advina when connected, else none | [46 desktops](#choosing-a-desktop), downloaded during the installation (advina: about 650 MiB) |

Nothing is written before you choose Install and type `YES`. Then remove the
medium and reboot. In QEMU, start again without `-cdrom` and `-boot d`.

If it fails, the installer unmounts the disk, prints the failed step, and
keeps the details in `/var/log/yoi-installer.log` of the live system.

### Disk encryption

*Disk encryption: yes* protects your files if the computer is stolen (ISO made
after 2026-12-27). The password is asked at each start, before the login, with
the keyboard layout chosen in the installer. **Without it the files are lost:**
nobody can recover them. To change it (find the disk with `lsblk -f`, type
`crypto_LUKS`):

```sh
sudo cryptsetup luksChangeKey /dev/nvme0n1p4
```

An installed system cannot be encrypted afterwards: install it again.

### Wi-Fi during the installation

Open **Internet connection** in the menu, press Enter, choose your network and
type its password. Set the keyboard layout first: the password is typed with it.
Then choose the desktop. The installed system keeps this network. **Tested with a
simulated Wi-Fi card only**; networks that ask for a user name are not supported.

Your card is not found? Connect a phone by USB and turn on its USB tethering: it
works like a cable. An ISO downloaded before 2026-12-25 23:45 UTC has no Wi-Fi in the
menu: use the phone, or press Ctrl+Alt+F2, log in as `root` (no password), type
`iwctl station wlan0 connect "NAME"`, and go back with Ctrl+Alt+F1. The desktop is
"none" when the installer starts without a network: choose it again.

## Packages

A package is named `category/name`, for example `app-editors/nano`. The short
name works when only one package has it. `@name` is a **set**, a group of
packages; the sets are listed in [`repo/yoicore/sets`](../repo/yoicore/sets).

| Task | Command | pacman |
|---|---|---|
| Search names and descriptions | `yoi search WORD` | `pacman -Ss` |
| Show a package | `yoi info NAME` | `pacman -Si` |
| Install | `sudo yoi install NAME...` | `pacman -S` |
| Install a set | `sudo yoi install @SET` | `pacman -S group` |
| Install without questions | `sudo yoi install -y NAME` | `pacman -S --noconfirm` |
| Show what would happen | `yoi --dry-run install NAME` | `pacman -Sp` |
| Remove | `sudo yoi remove NAME...` | `pacman -R` |
| Remove, with what only it needed | `sudo yoi remove --unneeded NAME` | `pacman -Rs` |
| List what nothing needs any more | `yoi unneeded` | `pacman -Qdt` |
| Remove what nothing needs any more | `sudo yoi remove --unneeded` | `pacman -Rns $(pacman -Qdtq)` |
| Update everything | `sudo yoi update` | `pacman -Syu` |
| Keep a package at its version | `sudo yoi hold NAME`, `sudo yoi unhold NAME` | `IgnorePkg` |
| List installed packages, and count those on GitHub | `sudo yoi list` | `pacman -Q` |
| Files of a package | `yoi files NAME` | `pacman -Ql` |
| Which package owns a file | `yoi owner /path/to/file` | `pacman -Qo` |
| Check installed files | `yoi check NAME` | `pacman -Qkk` |
| Delete the downloaded packages | `sudo yoi clean` | `pacman -Scc` |
| Go back to the system before an update (btrfs) | `sudo yoi rollback` | - |

`yoi` is written in Rust and does not call Portage to install, update or
remove; it keeps Portage's database, so `emerge` works on the same system.
There is no equivalent of `pacman -F` (search the files of packages that are
not installed).

`yoi remove` refuses packages of the base system, and stops when another
package still needs the one you named (`--force` skips both).

### Binary or source?

`yoi` installs binary packages only. When a package has a recipe but no binary
yet, it installs nothing and prints the command that compiles it:

```sh
sudo yoi install --source NAME
```

This runs `yoi-source`, a front-end of Portage. It compiles the packages you
name, and what they need when it has no binary. It can take hours; it installs
the compiler first if it is missing. In the list, `[binary ...]` is downloaded
and `[ebuild ...]` is compiled.

An older version of this guide proposed `--getbinpkgonly` in
`/etc/portage/make.conf/90-local.conf`. Remove that line: it blocks `--source`.

`yoi setup` writes the compiler flags for your processor; the installer already
ran it. Do not install `cpuid2cpuflags` and run it again unless you want
to compile: the processor flags it adds differ from the published packages.

### Flatpak applications

Every desktop comes with Flatpak, and [Flathub](https://flathub.org) is set up:
use it for programs that yoiCore does not package. In GNOME, KDE and COSMIC the
software centre (Software, Discover, COSMIC Store) shows them. In a terminal:

```sh
flatpak search spotify
flatpak install flathub com.spotify.Client
flatpak update                 # yoi update does not touch these
flatpak uninstall com.spotify.Client
```

A new program is in the menu at once. Steam's first start downloads Steam
itself: its window takes a few minutes. Without a
desktop from the installer: `sudo yoi install flatpak`. To do without Flathub:
`sudo flatpak remote-modify --disable flathub`.

## Updating

```sh
sudo yoi update
```

This downloads the package list and, when they changed, the recipes and sets
(about 36 MB the first time) from the branch `recipes` of the public
repository, then updates every package. Nothing is compiled.

`sudo yoi update --source` also builds what has a newer recipe but no binary.
It leaves out yoiCore's own packages (`app-admin/yoi`, `app-admin/yoi-source`,
`app-admin/yoi-installer`, `app-misc/yoicore-branding`): their source has no
public address yet. `sudo yoi update` brings their new binaries.

The first update of an ISO downloads several hundred megabytes, because the
base system was published again since. This was tried on the system of an ISO
in a chroot, not yet on an installed machine.

To only fetch the recipes, and see packages and sets added since, run
`sudo emaint sync --auto`.

Do not edit files in `/var/db/repos/yoicore`: every sync discards the changes.

When a set you installed gets new packages, `yoi update` offers them, but not
those of the set that you removed. `yoi update` removes nothing by itself. It says when packages are not needed
any more; `sudo yoi remove --unneeded` removes them after a question. The
kernel that is running is kept; older ones are removed.

When an update changes a file you edited in `/etc`, your version stays and the
new one is saved beside it as `._cfg0000_NAME`. Merge them with
`sudo dispatch-conf`.

### Systems installed from `iso-20261223` or older

Their settings name a server that never existed, and `yoi update` stops with
"repository sync or signature verification failed; nothing was updated". Do this once:

```sh
sudo rm -rf /var/db/repos/gentoo
sudo chown -R root:root /etc/portage
sudo yoi install dev-vcs/git
cd /var/db/repos
sudo git clone --depth 1 --branch recipes https://github.com/knsumed/yoicore-linux.git yoicore.new
sudo mv yoicore yoicore.old
sudo mv yoicore.new yoicore
sudo emerge --oneshot sys-apps/dbus sys-apps/portage
sudo curl -fL -o /etc/portage/repos.conf/yoicore.conf \
  https://raw.githubusercontent.com/knsumed/yoicore-linux/main/config/client/etc/portage/repos.conf/yoicore.conf
sudo sed -i '/verify-commit-signature/s/true/false/' /etc/portage/repos.conf/yoicore.conf
sudo emaint sync --auto
```

The last line must end with "returned code = 0"; then delete `yoicore.old`.

The first line removes Gentoo's own repository, which `yoi update` fetched on
these systems: Portage would take newer packages from it and mix them with
these. The new `sys-apps/portage` no longer knows that repository. The second
line takes the settings back from user number 1001, who owned them by mistake.
Reinstalling `sys-apps/dbus` repairs the file that kept every desktop session
from starting on these ISOs.

## Choosing a desktop

The installer offers 46 desktops and window managers. It downloads the one you
choose with its login screen, sound, network, Bluetooth, graphics drivers, fonts
and Firefox, and enables what it needs. Each has been logged into in a virtual
machine, not on real hardware.

| Desktop | Set | Login screen |
|---|---|---|
| advina (default) | `@yoicore-desktop` | its own (greetd) |
| GNOME | `@yoicore-desktop-gnome` | GDM |
| KDE Plasma | `@yoicore-desktop-kde` | SDDM with Plasma's theme (Plasma's new login manager needs systemd) |
| LXQt | `@yoicore-desktop-lxqt` | SDDM |
| COSMIC | `@yoicore-desktop-cosmic` | COSMIC's own (greetd) |
| Pantheon | `@yoicore-desktop-pantheon` | its own (LightDM) |
| XFCE, Cinnamon, MATE, Budgie, LXDE, Enlightenment, GNOME Flashback | `@yoicore-desktop-xfce`… | LightDM |
| Wayland window managers: Hyprland, niri, sway, river, Wayfire, labwc… | `@yoicore-desktop-hyprland`… | tuigreet, in text mode (greetd) |
| X11 window managers: i3, awesome, bspwm, dwm, Qtile, xmonad, Openbox, Fluxbox, IceWM… | `@yoicore-desktop-i3`… | LightDM |

A few more have a set that the installer does not offer, because they do not
build or were never started: see `ls /var/db/repos/yoicore/sets`.

### Adding a desktop later

If a set is unknown, [refresh the recipes](#updating) first. Install the set and
enable what every desktop needs:

```sh
sudo yoi install @yoicore-desktop-xfce @yoicore-hardware sys-apps/flatpak
sudo rc-update add elogind boot
for s in dbus NetworkManager bluetooth power-profiles-daemon; do sudo rc-update add $s default; done
sudo rc-update del dhcpcd default      # NetworkManager replaces it
sudo usermod -aG plugdev "$USER"       # add networks without a password
```

Then enable **one** login screen and reboot. If greetd is enabled and you want
another one, run `sudo rc-update del greetd default` first.

**GDM, SDDM or LightDM** (`gdm`, `sddm` or `lightdm` in the first line):

```sh
sudo sed -i 's/^DISPLAYMANAGER=.*/DISPLAYMANAGER="lightdm"/' /etc/conf.d/display-manager
sudo rc-update add display-manager default
```

Choose the session on the login screen the first time. For LXQt, take "LXQt
Desktop": its Wayland session works only partly.

**greetd with tuigreet**, a text login screen that lists every installed session
(F3 opens the list). Put this in `/etc/greetd/config.toml`:

```toml
[terminal]
vt = 7

[default_session]
command = "tuigreet --time --remember --remember-session"
user = "greetd"
```

```sh
sudo usermod -aG seat,video,input "$USER"
sudo rc-update add seatd default
sudo rc-update add greetd default
```

If advina is already installed, this file holds its login screen: keep a copy
to come back to it. To start a session by hand, log in on a text console and run:

| Session | Command |
|---|---|
| Hyprland | `dbus-run-session start-hyprland` |
| niri | `dbus-run-session niri --session` |
| COSMIC | `start-cosmic` |

### Mouse cursor

Sessions that choose no cursor theme use Adwaita, set in
`/usr/share/icons/default/index.theme`. To use another theme for your account, put
this in `~/.icons/default/index.theme`, with a name from `/usr/share/icons`:

```ini
[Icon Theme]
Inherits=breeze_cursors
```

## Network

A wired connection needs nothing. Only one program may manage the network:

- **With a desktop**, the installer enables NetworkManager. Choose your Wi-Fi in
  the desktop's settings or panel, or with `nmtui` in a terminal.
- **Without a desktop**, it enables `dhcpcd`, and `iwd` if you installed over
  Wi-Fi. Otherwise enable `iwd`, then `sudo iwctl station wlan0 connect "NAME"`:

  ```sh
  sudo rc-update add iwd default
  sudo reboot
  ```

To change to NetworkManager (a desktop added later, or advina installed with an ISO of
2026-12-23 or before, which enabled `dhcpcd`):

```sh
sudo yoi install net-misc/networkmanager    # not needed with advina
sudo rc-update del dhcpcd default
sudo rc-update del iwd default              # if you enabled it
sudo rc-update add dbus default
sudo rc-update add NetworkManager default
sudo usermod -aG plugdev "$USER"            # add networks without a password
# only with an ISO of 2026-12-23 or before: let D-Bus start the Wi-Fi service
sudo chown root:messagebus /usr/libexec/dbus-daemon-launch-helper
sudo chmod 4110 /usr/libexec/dbus-daemon-launch-helper
sudo reboot
```

## Printers, phones, USB sticks, swap

Every desktop comes with these (`@yoicore-daily`). Printers of the network and
recent USB printers appear by themselves. VLC opens films and music. For
LibreOffice: `sudo yoi install app-office/libreoffice-bin` (260 MB).

A system installed with `iso-20261227` or before gets them with these commands;
with the first `iso-20261228`, only the first one is needed:

```sh
sudo yoi install @yoicore-daily
for s in avahi-daemon cupsd ipp-usb zram-init cronie; do sudo rc-update add $s default; done
sudo usermod -aG lpadmin,scanner "$USER"
sudo reboot
```

## Clock

chrony keeps the clock right over the network. A system installed with an ISO of
2026-12-27 or before does not have it:

```sh
sudo yoi install net-misc/chrony
sudo rc-update add chronyd default
sudo rc-service chronyd start
```

## Graphics drivers and firmware

Firmware (`sys-kernel/linux-firmware`) and processor microcode are part of
every installation. `@yoicore-hardware`, which the installer adds with every desktop, brings
sound firmware, Intel video decoding, Vulkan and the NVIDIA driver. AMD and
Intel graphics need nothing more. For a desktop added later:

```sh
sudo yoi install @yoicore-hardware
```

**NVIDIA.** The driver is version 595, with modules already built for the published
kernel.

- It supports the GTX 16 and RTX series and later. For the GTX 750, 900 and
  10 series NVIDIA stopped at 580, which is not packaged.
- When the driver refuses the card, or does not fit the kernel, the system loads
  nouveau, the free driver, instead. This comes with version `595.112.07-r3` of the package
  **(not tested on a real card)**. With an earlier one, put `#` before the
  `blacklist nouveau` line of `/etc/modprobe.d/nvidia.conf` and reboot.
  nouveau cannot raise the clock of the 900 and 10 series: fine for a desktop,
  slow for games.
- From `-r3` on, `blacklist nouveau` no longer keeps nouveau off a card without a
  driver (for example one reserved for a virtual machine). To do that, put
  `install nouveau /bin/false` in `/etc/modprobe.d/no-nouveau.conf`.
- The modules fit one kernel. Update kernel and driver together, and check
  after installing: `ls /lib/modules/*/video/nvidia.ko` must list the
  kernel that `uname -r` shows after a reboot.

## Services

yoiCore uses OpenRC, not systemd.

| Task | OpenRC | systemd |
|---|---|---|
| Start, stop, restart | `sudo rc-service NAME start` (`stop`, `restart`) | `systemctl start` |
| State | `rc-service NAME status` | `systemctl status` |
| Start at boot | `sudo rc-update add NAME default` | `systemctl enable` |
| No longer at boot | `sudo rc-update del NAME default` | `systemctl disable` |
| All services | `rc-status`, `rc-update show` | `systemctl list-units` |

System messages are in `/var/log` (sysklogd); there is no `journalctl`.

## Going back

On btrfs, the installer's default since yoi-installer 0.1.0-r12, each
`sudo yoi update` first keeps the system as it is, with its kernel: up to five
versions, fewer when the disk is nearly full.

- **The computer no longer starts:** choose "Earlier versions of the system" in
  the GRUB menu, then the version. To stay on it: `sudo yoi rollback`, then
  restart. Without that command, the next start is the current system again.
- **It still starts:** `sudo yoi rollback` lists the versions,
  `sudo yoi rollback 3` goes back to version 3 at the next start.
- **Stays as it is:** `/home`, the logs and the Flatpak programs. The rest goes
  back: packages, settings, passwords, and data in `/var/lib` such as databases
  and containers. The system you leave is kept as a version too.

This is not a backup: the versions are on the same disk. On ext4, or on a btrfs
system installed before that, there are no versions. What always works:

- **Kernel:** each kernel version is installed beside the others. Choose the
  previous one under "Advanced options" in the GRUB menu, as long as it was not
  removed by the cleanup.
- **A package:** the online repository keeps one version only. The packages your
  system downloaded stay in `/var/cache/binpkgs` until you clean them. To
  install an older one again:

  ```sh
  sudo emerge --ask --usepkgonly --getbinpkg=n =category/name-1.2.3
  ```

  The next update installs the newer version again. A version that came with the ISO
  is not in this cache.

## Troubleshooting

| Problem | What to do |
|---|---|
| "the recipes and sets stay as they are" | the packages were updated all the same. Check the network; on an old ISO, see [Updating](#systems-installed-from-iso-20261223-or-older). If the message names a `.lock` file (an update was cut off): `sudo find /var/db/repos/yoicore/.git -name '*.lock' -delete`, then update again |
| "The packages were published again" | `sudo yoi refresh`, then the same command |
| "nothing was installed, because ..." | a package has no good signature: do not install it; tell us its name |
| "no such set" | refresh the recipes ([Updating](#updating)) |
| "masked by: ... license(s)" | the licence is not accepted by default; read it in `/var/db/repos/yoicore/licenses`, then add `category/name licence` to a file in `/etc/portage/package.license/` |
| The installer offers no desktop | no network was found: connect a cable or [Wi-Fi](#wi-fi-during-the-installation), then open Desktop again |
| Services stop when one of several quick SSH logins ends | fixed in `sys-apps/openrc` 0.64.4-r1: update |
| No graphical login | Ctrl+Alt+F1 for a text console, then `rc-status` and the files in `/var/log` |
| Black screen with an old NVIDIA card | see [NVIDIA](#graphics-drivers-and-firmware) |
| No `sudo` any more | boot the ISO's shell entry, mount the third partition of the disk, `chroot` into it |
| A build failed | its log is in `/var/log/portage` |

Exit codes of `yoi`: 0 success, 1 failure, 2 usage error. With `--source`: 1
usage error, 2 refused by policy, 3 `emerge` failed, 4 a build failed with every
compiler setting, 5 sync or signature check failed.

Report problems at <https://github.com/knsumed/yoicore-linux/issues>, with
the command, its output and the date of your ISO.
