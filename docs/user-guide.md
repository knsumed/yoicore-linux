# yoiCore-linux user guide

yoiCore-linux is a prototype: read the [status](../README.md#status) first. What
has never been tried on a running system is marked **(not tested)**.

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
| Disk `*` | the only disk, if there is one | 16 GiB or more. **Everything on it is erased**, unless you choose [dual or triple boot](#beside-windows) or [manual partitioning](#manual-partitioning) |
| Filesystem | btrfs | can [go back](#going-back) after a bad update; ext4 cannot |
| Bootloader | GRUB, for the firmware detected | |
| Hostname | `yoicore` | |
| Root password | locked | you administer with `sudo` |
| User account `*` | | member of `wheel`, which may use `sudo` |
| SSH server | disabled | |
| Desktop | KDE Plasma when connected, else none | [46 desktops](#choosing-a-desktop), downloaded during the installation |

Nothing is written before you choose Install and type `YES`. Then remove the
medium and reboot. In QEMU, start again without `-cdrom` and `-boot d`.

If it fails, the installer unmounts the disk, prints the failed step, and
keeps the details in `/var/log/yoi-installer.log` of the live system. To send
them to us, copy them to a second USB stick: Ctrl+Alt+F2, `lsblk` to find its
name, then `mount /dev/sdX1 /mnt`, `cp /var/log/yoi-installer.log /mnt/` and
`umount /mnt`. An installation that succeeded has the file too (`sudo`).

### Beside Windows

With an ISO made after 2026-12-29, yoiCore can use the free space of a disk and
leave Windows as it is. **Tested with a stand-in for Windows only, not with a real
one: save your files on another disk first.**

In Windows:

1. Turn off fast startup: Control Panel > Power Options > *Choose what the power
   buttons do* > *Change settings that are currently unavailable* > untick *Turn on
   fast startup*.
2. If BitLocker or *Device encryption* is on, write down your recovery key
   (<https://account.microsoft.com/devices/recoverykey>). Windows may ask for it at
   its next start, because the order in which the systems start has changed.
3. Make room: right-click the Start button > *Disk Management* > right-click `C:` >
   *Shrink Volume*. Give 16 GiB at least, 60 GiB for a desktop and games. Leave the
   new space "Unallocated": do not make a volume in it.
4. Shut down (not "Restart" into the stick with programs open).

Then:

5. Turn off Secure Boot in the setup of the computer: yoiCore does not support it.
   Start the USB stick in UEFI mode (in the boot menu, the entry that says *UEFI*).
6. In the installer, open **Disk**, choose the disk, then **Dual or
   triple boot**. If it is not possible, the panel on the right says why. If the power
   went off during an earlier try, a partition of that try still holds the space.
   Delete it first in Disk Management: it has no letter, and nearly the size of the
   space you made in step 3.
7. Read the summary at **Install**: *Kept* lists the partitions that stay, *Created*
   what is added. Then type `YES`.

At each start a menu offers yoiCore and Windows. If Windows starts without the menu,
choose *yoiCore* in the boot menu of the computer (often F12, F9 or Esc), or put it
first in its setup. Windows may show a wrong hour after yoiCore has run: *Sync now*
in its date settings corrects it.

**Triple boot:** other Linux systems on the disk are kept too, and with an ISO made
after 2027-01-02 they are in the menu (Ubuntu, Fedora...). Install yoiCore last: a
system installed later is not in our menu, start it from the boot menu of the computer.

Windows on another disk of the computer gets its line in the menu too, also when
yoiCore erases a whole disk for itself (UEFI mode, ISO made after 2026-12-30; not for
a USB disk). **Not yet tried with two real disks.** Without the line, start Windows
from the boot menu of the computer.

The installer uses the largest free space of the disk, in one piece. To remove
yoiCore later, delete its partitions in Disk Management, never the one of 100 to
300 MB at the start of the disk: Windows starts from it.

### Manual partitioning

With an ISO made after 2027-01-02: open **Disk**, choose the disk, then **Manual
partitioning**.

1. *[Change partitions]* opens `cfdisk`. On an empty disk choose `gpt`. Make these, then
   choose *Write*, type `yes`, and *Quit*. **Write changes the disk at once**; a partition
   you delete there is lost.

   | For | Size | Needed |
   |---|---|---|
   | `/boot/efi` | 512 MiB, *Type*: EFI System | in UEFI mode; one that is there already will do |
   | `/boot` | 1 GiB | with btrfs (the default) or encryption |
   | `/` | 16 GiB or more, 60 for a desktop and games | always |
   | `/home` | as you like | no: your files, which a later installation can keep |
   | swap | as you like | no: compressed memory is used already |
   | no use | 1 MiB, *Type*: BIOS boot | in BIOS mode, with `gpt` |

2. Choose each partition and say what it is for. *FORMAT* erases it, *keep its files* does
   not. A partition left alone (`-`) is not touched.
3. Choose *[Done]*, then check *FORMATTED* and *Kept* at **Install** before you type `YES`.

To keep your files from an earlier Linux, keep its `/home` partition and use the same user
name. Disk encryption protects `/` only, not a `/home` or swap of their own. All partitions
must be on one disk.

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

## The program "yoi"

It opens at the first login, and from the menu when you type `yoi`: updates and
the way back, programs and games to tick and install, repair of sound, network,
Bluetooth and packages. All it does can also be done with the commands below. A
system installed with `iso-20261229` or before gets it with `sudo yoi update`.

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
| Do the first setup of a database (mariadb, postgresql) or of waydroid | `sudo yoi configure NAME` | |
| List installed packages, and count those on GitHub | `sudo yoi list` | `pacman -Q` |
| Files of a package | `yoi files NAME` | `pacman -Ql` |
| Which package owns a file | `yoi owner /path/to/file` | `pacman -Qo` |
| Check installed files | `sudo yoi check NAME` | `pacman -Qkk` |
| Delete the downloaded packages (`yoi` keeps them only after an error or `--download-only`); on btrfs it also offers to delete [earlier versions](#going-back) of the system | `sudo yoi clean` | `pacman -Scc` |
| Go back to the system before an update (btrfs) | `sudo yoi rollback` | - |

`yoi` is the only package manager, and it is written in Rust.
There is no equivalent of `pacman -F` (search the files of packages that are
not installed).

`yoi remove` refuses packages of the base system, and stops when another
package still needs the one you named (`--force` skips both).

Update before you install something new: programs are built for the libraries of
now. `yoi install` says when updates are waiting; the "yoi" window updates first.

### Nothing is compiled here

Every package comes ready made. If the one you want is missing, look for it on
[Flathub](#flatpak-applications) or ask for it on
[GitHub](https://github.com/knsumed/yoicore-linux/issues).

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

### Games

Steam and Lutris come from Flathub, so they do not see the MangoHud of `yoi`, which
shows the FPS in the games of Heroic. For the games of Steam and Lutris **(not tested)**:

```sh
flatpak install flathub org.freedesktop.Platform.VulkanLayer.MangoHud//26.08
flatpak override --user --env=MANGOHUD=1 com.valvesoftware.Steam
flatpak override --user --env=MANGOHUD=1 net.lutris.Lutris
```

### Virtual machines

The "yoi" window also starts the service that Virtual Machine Manager needs. After
`sudo yoi install app-emulation/virt-manager` in a terminal:

```sh
sudo rc-update add libvirtd default
sudo rc-service libvirtd start
```

## Updating

```sh
sudo yoi update
```

This downloads the package list, then updates every package. Nothing is compiled.

If the power fails or an error stops it, run `sudo yoi update` again: it says
that it finishes the interrupted update, and installs again what may be damaged.
It does the same when the start files of a new kernel could not be made.

"updates have to wait" names the package that stops them. If it is no longer in the
repository, remove it with the command shown; if it has no new build yet, try
again in some days.

The first update of an ISO downloads several hundred megabytes, because the
base system was published again since. This was tried on the system of an ISO
in a chroot, not yet on an installed machine.

On a system installed before `iso-20261229`, the second update removes the
750 MB of recipes, which `yoi` no longer needs.

When a set you installed gets new packages, `yoi update` offers them, but not
those of the set that you removed. On a system installed before 31 December
2026, the "yoi" window only names them; `sudo yoi update` in a terminal asks
once.

`yoi update` removes old kernels, also from `/boot`: it keeps the one that is
running and the newest two. It removes none when the running kernel is not one
of the installed ones: in a chroot from the ISO, or with a kernel you made
yourself. Then remove old ones by name:
`sudo yoi remove --force sys-kernel/vanilla-kernel:VERSION`. After `sudo yoi hold vanilla-kernel` it removes
none, and installs no new one. It removes nothing else by itself. It says when
packages are not needed any more; `sudo yoi remove --unneeded` removes them
after a question.

When an update changes a file you edited in `/etc`, your version stays and the
new one is saved beside it as `._cfg0000_NAME`. Compare
them with `diff -u FILE ._cfg0000_FILE`, take over what you want, and delete
the new one.

### Systems installed from `iso-20261223` or older

Their `yoi` cannot update them. Keep your files, and install from a newer ISO.

## Choosing a desktop

The installer offers 46 desktops and window managers. It downloads the one you
choose with its login screen, sound, network, Bluetooth, graphics drivers, fonts
and Firefox, and enables what it needs. Each has been logged into in a virtual
machine, not on real hardware.

| Desktop | Set | Login screen |
|---|---|---|
| advina | `@yoicore-desktop` | its own (greetd) |
| GNOME | `@yoicore-desktop-gnome` | GDM |
| KDE Plasma | `@yoicore-desktop-kde` | SDDM with Plasma's theme (Plasma's new login manager needs systemd) |
| LXQt | `@yoicore-desktop-lxqt` | SDDM |
| COSMIC | `@yoicore-desktop-cosmic` | COSMIC's own (greetd) |
| Pantheon | `@yoicore-desktop-pantheon` | its own (LightDM) |
| XFCE, Cinnamon, MATE, Budgie, LXDE, Enlightenment, GNOME Flashback | `@yoicore-desktop-xfce`… | LightDM |
| Wayland window managers: Hyprland, niri, sway, river, Wayfire, labwc… | `@yoicore-desktop-hyprland`… | tuigreet, in text mode (greetd) |
| X11 window managers: i3, awesome, bspwm, dwm, Qtile, xmonad, Openbox, Fluxbox, IceWM… | `@yoicore-desktop-i3`… | LightDM |

Hyprland opens with an empty screen: Super+Q opens a terminal, Super+R the list of
programs, Super+L locks the screen, Super+M leaves.

The collection of wallpapers of KDE Plasma (255 MB) is a package of its own:
`sudo yoi install kde-plasma/plasma-workspace-wallpapers`. If you use one of its pictures,
run this before `sudo yoi remove --unneeded`.

A few more have a set that the installer does not offer, because they do not
build or were never started: see `ls /usr/share/yoicore/repo/sets`.

### Adding a desktop later

The easy way: open **yoi**, choose **Desktop**, and press **Use it** next to the one
you want. It is installed next to yours, with its login screen. By hand:

If a set is unknown, run `sudo yoi update` first. Install the set and enable what
every desktop needs:

```sh
sudo yoi install @yoicore-desktop-xfce @yoicore-hardware-common sys-apps/flatpak
sudo rc-update add elogind boot
for s in dbus NetworkManager bluetooth power-profiles-daemon switcheroo-control \
  iio-sensor-proxy ufw avahi-daemon cupsd ipp-usb zram-init cronie; do
  sudo rc-update add $s default; done
sudo rc-update del dhcpcd default      # NetworkManager replaces it
sudo rc-update del iwd default         # and this one, if you installed over Wi-Fi
sudo usermod -aG plugdev,lpadmin,scanner "$USER"   # networks, printers, scanners
```

Choose your Wi-Fi again in the new desktop, or with `nmtui`.

Then enable **one** login screen and reboot. If another one is enabled, turn it off
first: `sudo rc-update del greetd default`, or `sudo rc-update del display-manager
default` for GDM, SDDM and LightDM.

**GDM, SDDM or LightDM** (`gdm`, `sddm` or `lightdm` in the first line):

```sh
sudo sed -i 's/^DISPLAYMANAGER=.*/DISPLAYMANAGER="lightdm"/' /etc/conf.d/display-manager
sudo rc-update add display-manager default
```

For KDE Plasma, give SDDM its look:

```sh
sudo mkdir -p /etc/sddm.conf.d
printf '[Theme]\nCurrent=breeze\n' | sudo tee /etc/sddm.conf.d/50-yoicore.conf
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
sudo usermod -aG seat,video "$USER"
sudo rc-update add seatd default
sudo rc-update add greetd default
```

Until December 2026 yoiCore also added you to the group `input` for these
desktops. They do not need it, and it lets every program read what you type,
passwords too. Leave the group, then log out, unless a program such as a key
remapper needs it: `sudo gpasswd -d "$USER" input`.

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

A VPN is added in the network settings of the desktop. WireGuard and OpenVPN are
there; for others, install `net-vpn/networkmanager-openconnect`, `-l2tp` or `-vpnc`.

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

## Language

KDE Plasma installs the language you choose in its settings (Region & Language).
On another desktop, or if the language is missing, for French:

```sh
echo 'fr_FR.UTF-8 UTF-8' | sudo tee -a /etc/locale.gen
sudo locale-gen
```

Then choose it in the settings of the desktop, and log out and in. `grep UTF-8
/usr/share/i18n/SUPPORTED` lists the names; copy the whole line.

If your desktop has no such setting (sway, i3, Hyprland...), change the language of
the whole system, then restart:

```sh
sudo sed -i 's/^LANG=.*/LANG="fr_FR.UTF-8"/' /etc/env.d/02locale
sudo /usr/lib/yoi/env-update
```

### Typing Chinese, Japanese or Korean

When the language chosen in the installer is Japanese, Korean or simplified Chinese,
it is there already. For another language, or on an older installation, install Fcitx
with the engine of your language: `app-i18n/fcitx-chinese-addons`,
`app-i18n/fcitx-anthy` (Japanese) or `app-i18n/fcitx-hangul` (Korean):

```sh
sudo yoi install app-i18n/fcitx app-i18n/fcitx-qt app-i18n/fcitx-gtk \
  app-i18n/fcitx-configtool app-i18n/fcitx-anthy
```

In KDE Plasma, choose Fcitx in System Settings, *Virtual Keyboard*, log out and in,
and add the engine in its settings. **Not yet tried by us.**

### Spelling

Dictionaries for English, French, German, Spanish, Italian and Brazilian Portuguese
come with every desktop. `yoi search myspell` lists the others.

## Private files

Since the ISO after `iso-20261230`, other accounts of the computer cannot open your
home folder. On an older installation, once: `chmod 700 ~`

## Printers, phones, USB sticks, swap

Every desktop comes with these (`@yoicore-daily`). Printers of the network and
recent USB printers appear by themselves. VLC opens films and music. For
LibreOffice: `sudo yoi install app-office/libreoffice-bin`.

A system installed with `iso-20261227` or before gets them with these commands;
with the first `iso-20261228`, only the first one is needed:

```sh
sudo yoi install @yoicore-daily
for s in avahi-daemon cupsd ipp-usb zram-init cronie; do sudo rc-update add $s default; done
sudo usermod -aG lpadmin,scanner "$USER"
sudo reboot
```

### Printers

Turn the printer on, connect it, then look in the printer settings of your desktop.
If it is not there, choose "Add printer". We ran these drivers on a computer; we do
not have the printers themselves.

- **Network printers with AirPrint, and recent USB printers**: no driver to choose.
- **HP** (most Deskjet, Officejet, PSC, Photosmart and LaserJet), **Epson** (EcoTank
  such as L3110, Stylus, XP, WF), laser printers of **Brother** and **Samsung**, inkjet
  printers of **Canon**: drivers for many models are installed. The scanner of older HP
  devices on USB has its driver too.
- **HP LaserJet Pro P1102, P1566, P1606**: choose the driver with `foo2zjs` in its
  name, not the one that says "requires proprietary plugin".

**HP models that need HP's own plugin**, for example LaserJet Pro M125 to M128 and M26,
LaserJet M1132, Deskjet 2800 and 4200. Their driver is in the list with the words
"requires proprietary plugin", but it prints nothing without this plugin, and we may
not ship it. If the printer has Wi-Fi or a network socket and knows AirPrint (see its
manual), connect it to your network instead of USB: it then needs no driver. The
command `hp-plugin` is there to get the plugin from HP; we have not tested it.
For the LaserJet CP1025nw there is also a free driver: choose the one with `foo2zjs`
in its name.

**HP LaserJet 1000, 1005, 1018, 1020, P1005 to P1008 and P1505** forget their firmware
each time they are switched off. We found no permission from HP to ship this file. Once
you have it, yoiCore sends it to the printer each time the printer is switched on. In the
list of drivers, choose the one with `foo2zjs` or `foo2xqx` in its name.

| Printer | File | Folder |
|---|---|---|
| 1000, 1005, 1018, 1020 | `sihp1000.dl`, `sihp1005.dl`, `sihp1018.dl`, `sihp1020.dl` | `/usr/share/foo2zjs/firmware/` |
| P1005 and P1007 | `sihpP1005.dl` | `/usr/share/foo2xqx/firmware/` |
| P1006 and P1008 | `sihpP1006.dl` | `/usr/share/foo2xqx/firmware/` |
| P1505 | `sihpP1505.dl` | `/usr/share/foo2xqx/firmware/` |

The source archive of the driver foo2zjs has these files with the ending `.img`.
Change such a file into the right form like this, then switch the printer off and on:

```sh
arm2hpdl sihp1020.img | sudo tee /usr/share/foo2zjs/firmware/sihp1020.dl > /dev/null
```

## Firewall

With a desktop, `ufw` runs from the installation on: nothing from the network
comes in, except SSH if you start `sshd`, KDE Connect, LocalSend, and what
printers, virtual machines and containers need. What you open yourself, such as a
web page or a download, always works.

```sh
sudo ufw status            # what is open
sudo ufw allow 25565       # open a port, for example for a Minecraft server
sudo ufw delete allow 25565
```

A system installed with `iso-20261229` or before has the firewall after
`sudo yoi update`, but off. To turn it on:

```sh
sudo rc-update add ufw default
sudo rc-service ufw start
```

An installation without a desktop has none: `sudo yoi install net-firewall/ufw`,
then the same two commands.

## Clock

chrony keeps the clock right over the network. Before `app-admin/openrc-settingsd`
1.5.0-r2, a change of the time zone in KDE's settings switched it off. After the
update, tick "Set date and time automatically" there again, or use the last two of
these commands. A system installed with an ISO of 2026-12-27 or before does not
have chrony, and needs all three:

```sh
sudo yoi install net-misc/chrony
sudo rc-update add chronyd default
sudo rc-service chronyd start
```

## Graphics drivers and firmware

Firmware (`sys-kernel/linux-firmware`) and processor microcode are part of
every installation. `@yoicore-hardware-common`, which the installer adds with every desktop,
brings sound firmware, Intel video decoding and Vulkan. AMD and Intel graphics need nothing more.

**NVIDIA.** The driver is version 595, with modules already built for the published
kernel. The installer adds it when an NVIDIA card is in the computer. For a card that you
put in later (nouveau shows the desktop until then), run this and restart:

```sh
sudo yoi install @yoicore-hardware
```

Systems installed with an ISO of 2026-12-30 or before have the driver in any case, and keep
it. Without an NVIDIA card, this removes it (1 GB):

```sh
sudo yoi update
sudo yoi install @yoicore-hardware-common
sudo yoi remove @yoicore-hardware
```

If advina was chosen in the installer, the last two are:

```sh
sudo yoi install @yoicore-advina @yoicore-hardware-common www-client/firefox-bin
sudo yoi remove @yoicore-desktop
```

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
- After an update of the driver and a restart, run `flatpak update` once, or Steam and
  other Flatpak programs do not find the card. The "yoi" window does it for you.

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

### A new major version of PostgreSQL

It cannot read the data of the old one, so `yoi` keeps the old server as long as
`/var/lib/postgresql/OLD/data` is there. Move the data while both are installed,
with `pg_dumpall` or `pg_upgrade`, then delete that directory:
`sudo yoi remove --unneeded` removes the old server.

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

The versions hold disk space. When the disk is full, `sudo yoi clean` offers to
delete all but the newest.

This is not a backup: the versions are on the same disk. On ext4, or on a btrfs
system installed before that, there are no versions. What always works:

- **Kernel:** each kernel version is installed beside the others. Choose the
  previous one under "Advanced options" in the GRUB menu. The one that is
  running and the newest two stay.
- **A package:** the online repository keeps one version only.

## Troubleshooting

| Problem | What to do |
|---|---|
| "The packages were published again" | `sudo yoi refresh`, then the same command |
| "nothing was installed, because ..." | a package has no good signature: do not install it; tell us its name |
| "no such set" | `sudo yoi update` brings the newest sets |
| The installer offers no desktop | no network was found: connect a cable or [Wi-Fi](#wi-fi-during-the-installation), then open Desktop again |
| Services stop when one of several quick SSH logins ends | fixed in `sys-apps/openrc` 0.64.4-r1: update |
| No graphical login | Ctrl+Alt+F1 for a text console, then `rc-status` and the files in `/var/log` |
| Black screen with an old NVIDIA card | see [NVIDIA](#graphics-drivers-and-firmware) |
| `yoi update`: "its key is expired" or an unknown key | the computer missed the change of our key. Download [our public key](https://github.com/knsumed/yoicore-linux/tree/main/repo/yoicore/sec-keys/openpgp-keys-yoicore/files) (the newest), check that `gpg --show-keys FILE` prints `3022F7B2AA988975D6DED69862AA530BB3678F63` first, then `sudo cp FILE /usr/share/openpgp-keys/yoicore.asc` |
| Wrong keyboard layout after the installation | in your session: the keyboard settings of the desktop. For the text console, the login screen and sway, i3 or Hyprland, with the name of your layout instead of `fr`, then restart: `sudo sed -i 's/^keymap=.*/keymap="fr"/' /etc/conf.d/keymaps`, `sudo sed -i 's/"XkbLayout" ".*"/"XkbLayout" "fr"/' /etc/X11/xorg.conf.d/00-keyboard.conf` and `sudo sed -i 's/_LAYOUT=.*/_LAYOUT="fr"/' /etc/env.d/02keyboard && sudo /usr/lib/yoi/env-update`. A few names differ on the console: `uk` there is `gb` in the other two, `be-latin1` is `be`. The password of the disk encryption keeps its layout |
| Forgotten password | the steps of the next line, then `passwd YOURNAME`, `exit` and `reboot`. A lost password of the disk encryption cannot be replaced |
| The system starts, but not up to the login | GRUB menu, "Advanced options", the entry with "recovery mode": a shell of the administrator. Press Enter when it asks (or type the password of root, if you gave it one). `mount -o remount,rw /` allows changes, `exit` goes on |
| No `sudo` any more | boot the ISO's shell entry. Its keyboard is US: type `loadkeys fr` (the name of your layout in the installer) first, or passwords are typed with the wrong keys. For this first command, press the keys `loqdkeys fr` on an AZERTY keyboard, `loadkezs de` on a QWERTZ one. Then `lsblk -f` shows the partition of yoiCore (btrfs or ext4); `mount -o subvol=@ PARTITION /mnt` (ext4: without `-o subvol=@`; encrypted: `cryptsetup open` first), then `chroot /mnt` |

Exit codes of `yoi`: 0 success, 1 failure, 2 usage error.

Report problems at <https://github.com/knsumed/yoicore-linux/issues>, with
the command, its output and the date of your ISO.
