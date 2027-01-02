# SPDX-License-Identifier: GPL-2.0-only
"""Installer tests U-INS-1..7 (no disk is touched)."""

import time
import threading
import io
import subprocess
from pathlib import Path

import pytest

from yoi_installer import answers, cli, disks, hub, steps
from yoi_installer.executor import Executor, InstallError
from yoi_installer.plan import DESKTOPS, InstallPlan, PlanError, User

HERE = Path(__file__).parent
EXAMPLE = HERE.parent / "examples/answers.toml"
HASH = "$6$yoicoretest$asIquwvpevJWg5UxvUa3Tudi35rhZytgoKw2pHdXXVGxlsK8kr6Y1Re7WBwPKxsVcSt6zvn4XX4lfyRc9QTB7."


def make_plan(**kw):
    base = dict(disk="/dev/vda", filesystem="ext4", user=User("tester", password_hash=HASH))
    base.update(kw)
    return InstallPlan(**base).validate()


def argvs(step_list):
    return [s.argv for s in step_list if s.kind == "run"]


# --- U-INS-1: answers file ----------------------------------------------------------

def test_example_answers_file_loads():
    plan = answers.load(EXAMPLE, detect_firmware=lambda: "bios")
    assert plan.disk == "/dev/vda" and plan.filesystem == "btrfs"
    assert plan.firmware == "bios" and plan.user.name == "tester"
    assert plan.root_password_hash is None


@pytest.mark.parametrize("data,msg", [
    ({"user": {"name": "a", "password": "xxxxxx"}}, "device is required"),
    ({"disk": {"device": "/dev/vda"}}, "name is required"),
    ({"disk": {"device": "/dev/vda", "size": 1}, "user": {"name": "a"}}, "unknown key"),
    ({"bogus": {}}, "unknown section"),
    ({"disk": {"device": "/dev/vda", "filesystem": "xfs"},
      "user": {"name": "tester", "password": "secret1"}}, "filesystem must be"),
    ({"disk": {"device": "/dev/vda"}, "user": {"name": "tester"}}, "exactly one of"),
    ({"disk": {"device": "/dev/vda"},
      "user": {"name": "tester", "password": "secret1", "password_hash": HASH}}, "exactly one"),
    ({"disk": {"device": "/dev/vda"}, "user": {"name": "tester", "password_hash": "plain"}},
     "crypt"),
    ({"disk": {"device": "/dev/vda"}, "user": {"name": "root", "password": "secret1"}},
     "invalid user name"),
    ({"disk": {"device": "/dev/vda"}, "user": {"name": "tester", "password": ""}},
     "exactly one of"),
    ({"disk": {"device": "vda"}, "user": {"name": "tester", "password": "secret1"}},
     "/dev path"),
    ({"disk": {"device": "/dev/vda"}, "system": {"hostname": "-bad"},
      "user": {"name": "tester", "password": "secret1"}}, "hostname"),
    ({"disk": {"device": "/dev/vda"}, "system": {"timezone": "../../etc/passwd"},
      "user": {"name": "tester", "password": "secret1"}}, "timezone"),
])
def test_invalid_answers_rejected(data, msg):
    with pytest.raises(PlanError, match=msg):
        answers.plan_from_dict(data, detect_firmware=lambda: "uefi")


def test_invalid_toml(tmp_path):
    p = tmp_path / "a.toml"
    p.write_text("[disk\n")
    with pytest.raises(PlanError, match="invalid TOML"):
        answers.load(p)


# --- U-INS-2: disks and layout -----------------------------------------------------------

def test_parse_lsblk_filters():
    found = disks.parse_lsblk((HERE / "data/lsblk.json").read_text())
    assert [d.path for d in found] == ["/dev/sda", "/dev/vda", "/dev/nvme0n1"]
    assert found[0].model == "Samsung SSD 870"
    assert "20.0 GiB" in found[1].label()


@pytest.mark.parametrize("disk,n,part", [("/dev/sda", 3, "/dev/sda3"), ("/dev/vda", 1, "/dev/vda1"),
                                         ("/dev/nvme0n1", 2, "/dev/nvme0n1p2"),
                                         ("/dev/mmcblk0", 3, "/dev/mmcblk0p3"),
                                         ("/dev/loop0", 1, "/dev/loop0p1")])
def test_partition_names(disk, n, part):
    assert disks.partition(disk, n) == part


def test_sfdisk_layout_has_bios_esp_root():
    script = disks.sfdisk_script()
    assert script.startswith("label: gpt\n")
    assert script.index(disks.GUID_BIOS_BOOT) < script.index(disks.GUID_ESP) \
        < script.index(disks.GUID_ROOT_X86_64)
    assert "size=512MiB" in script


def test_firmware_mode(tmp_path):
    assert disks.firmware_mode(tmp_path) == "bios"
    (tmp_path / "sys/firmware/efi").mkdir(parents=True)
    assert disks.firmware_mode(tmp_path) == "uefi"


def test_uefi_boot_entry_replaces_its_old_one(tmp_path):
    """Else a medium that is still plugged in starts again instead of the new system."""
    assert not any("efibootmgr" in " ".join(x) for x in argvs(steps.build_steps(make_plan(firmware="bios"))))
    a = argvs(steps.build_steps(make_plan(firmware="uefi")))
    step = next(x for x in a if "efibootmgr" in " ".join(x))
    log = tmp_path / "log"
    for name, body in (("mountpoint", "exit 0"), ("efibootmgr", f"""[ $# -gt 0 ] || {{
            printf 'BootOrder: 0001\\nBoot0001* UEFI USB\\tx\\nBoot000A* yoiCore\\tHD(2)\\nBoot0003* yoiCore2\\n'; exit; }}
            echo "$@" >> {log}""")):
        (tmp_path / name).write_text(f"#!/bin/sh\n{body}\n")
        (tmp_path / name).chmod(0o755)
    subprocess.run(step, check=True, env={"PATH": f"{tmp_path}:/usr/bin:/bin"})
    assert log.read_text().splitlines() == [
        "--quiet --bootnum 000A --delete-bootnum",
        r"--quiet --create --disk /dev/vda --part 2 --label yoiCore --loader \EFI\BOOT\BOOTX64.EFI"]


# --- U-INS-3, U-INS-4: filesystem and bootloader ------------------------------------------------

def test_ext4_steps():
    a = argvs(steps.build_steps(make_plan(filesystem="ext4")))
    assert ("mkfs.ext4", "-F", "-L", "yoicore", "/dev/vda3") in a
    assert not any(x[0] == "mkfs.btrfs" for x in a)


def test_btrfs_steps():
    s = steps.build_steps(make_plan(filesystem="btrfs"))
    a = argvs(s)
    assert ("mkfs.btrfs", "-f", "-L", "yoicore", "/dev/vda4") in a
    fstab = next(x for x in s if x.kind == "fstab").fstab
    # An earlier version of the system starts with the same fstab: no subvol= for /.
    assert fstab[0] == ("/dev/vda4", "/", "btrfs", "noatime,compress=zstd", 0)
    assert ("/dev/vda4", "/home", "btrfs", "noatime,compress=zstd,subvol=@home", 0) in fstab
    assert ("/dev/vda3", "/boot", "ext4", "noatime", 2) in fstab
    root = a.index(("mount", "-o", "noatime,compress=zstd,subvol=@", "/dev/vda4", "/mnt/yoicore"))
    assert root < next(i for i, x in enumerate(a) if x[-1] == "/mnt/yoicore/var/log") < \
        next(i for i, x in enumerate(a) if x[0] == "unsquashfs")


def test_uefi_grub():
    a = argvs(steps.build_steps(make_plan(firmware="uefi")))
    grub = next(x for x in a if "grub-install" in x)
    assert "--target=x86_64-efi" in grub and "--removable" in grub


def test_bios_grub_on_disk():
    a = argvs(steps.build_steps(make_plan(firmware="bios")))
    grub = next(x for x in a if "grub-install" in x)
    assert "--target=i386-pc" in grub and grub[-1] == "/dev/vda"


def test_nvme_partitions_used():
    a = argvs(steps.build_steps(make_plan(disk="/dev/nvme0n1")))
    assert ("mount", "/dev/nvme0n1p3", "/mnt/yoicore") in a


# --- U-INS-5: users, sudo, root --------------------------------------------------------------------

def test_user_sudo_and_root_locked():
    s = steps.build_steps(make_plan())
    a = argvs(s)
    useradd = next(x for x in a if "useradd" in x)
    assert "wheel" in useradd[useradd.index("--groups") + 1].split(",")
    sudoers = next(x for x in s if x.kind == "write" and x.path.endswith("sudoers.d/10-wheel"))
    assert "%wheel ALL=(ALL:ALL) ALL" in sudoers.content and sudoers.mode == 0o440
    assert any("visudo" in x for x in a)
    assert ("chroot", "/mnt/yoicore", "passwd", "--lock", "root") in a


def test_password_never_in_argv_and_hidden_in_logs():
    s = steps.build_steps(make_plan(user=User("tester", password="s3cret!")))
    assert not any("s3cret!" in " ".join(x.argv) for x in s)
    pw = next(x for x in s if "chpasswd" in x.argv)
    assert pw.secret and pw.stdin == "tester:s3cret!\n"
    assert "s3cret!" not in Executor.describe(pw)


def test_root_password_hash():
    a = argvs(steps.build_steps(make_plan(root_password_hash=HASH)))
    assert not any("--lock" in x for x in a)


# --- U-INS-6: executor --------------------------------------------------------------------------------

def test_dry_run_prints_everything_and_runs_nothing():
    out = io.StringIO()
    called = []
    ex = Executor(dry_run=True, out=out, runner=lambda s: called.append(s) or 0)
    s = steps.build_steps(make_plan())
    ex.execute(s)
    text = out.getvalue()
    assert called == []
    assert text.count("\n[") + 1 >= len(s)
    assert "sfdisk --wipe always --wipe-partitions always /dev/vda <<< 'label: gpt" in text
    assert "UUID=<UUID of /dev/vda3>\t/\text4" in text
    assert text.index("wipefs") < text.index("mkfs.ext4") < text.index("unsquashfs") \
        < text.index("grub-install") < text.index("Unmount everything")


def test_execute_writes_files_and_fstab(tmp_path):
    plan = make_plan(target=tmp_path / "target")
    log = tmp_path / "install.log"
    ex = Executor(log_path=log, runner=lambda s: 0, uuid_of=lambda d: f"uuid-{d[-1]}")
    ex.execute(steps.build_steps(plan))
    t = tmp_path / "target"
    assert (t / "etc/conf.d/hostname").read_text() == 'hostname="yoicore"\n'
    assert "UUID=uuid-3\t/\text4\tnoatime\t0\t1" in (t / "etc/fstab").read_text()
    assert (t / "etc/sudoers.d/10-wheel").stat().st_mode & 0o777 == 0o440
    assert "installation finished" in log.read_text()
    assert HASH not in log.read_text()


def test_failure_stops_and_cleans_up(tmp_path):
    seen = []

    def runner(step):
        seen.append(step.argv)
        return 1 if step.argv[0] == "mkfs.ext4" else 0
    ex = Executor(log_path=tmp_path / "log", runner=runner)
    cleanup = [steps.run("cleanup", "umount", "--recursive", "--lazy", "/mnt/yoicore")]
    with pytest.raises(InstallError, match="Format root"):
        ex.execute(steps.build_steps(make_plan()), cleanup=cleanup)
    assert seen[-1] == ("umount", "--recursive", "--lazy", "/mnt/yoicore")
    assert not any(x[0] == "unsquashfs" for x in seen)


# --- U-INS-7, U-INS-9: interactive menu (hub) collects answers only ----------------------------

DISKS = [disks.Disk("/dev/vda", 20 * 1024**3, "QEMU HARDDISK", False),
         disks.Disk("/dev/vdb", 40 * 1024**3, "", True)]


def keys(h, *seq):
    for k in seq:
        if len(k) > 1 and k not in ("up", "down", "enter", "esc", "backspace", "pgup", "pgdn",
                                     "home", "end"):
            for ch in k:          # a word: type it
                h.handle(ch)
        else:
            h.handle(k)
        while h.job:              # wait for the background action
            h.poll()


def goto(h, key):
    h.prompt = None
    h.cursor = [e[0] for e in hub.ENTRIES].index(key)


def screen(h, w=100, ht=30):
    return "\n".join(hub.text_screen(h.draw(w, ht), w, ht))


def configure(h):
    goto(h, "disk"); keys(h, "enter", "enter", "enter")              # first disk, erased
    goto(h, "filesystem"); keys(h, "enter", "down", "enter")          # ext4
    goto(h, "hostname"); keys(h, "enter", *["backspace"] * 7, "bad host!", "enter")
    assert "invalid hostname" in screen(h)
    keys(h, "myhost", "enter")
    goto(h, "timezone"); keys(h, "enter", "/", "paris", "enter")      # search
    goto(h, "user"); keys(h, "enter", "Root", "enter")
    assert "user name" in screen(h)
    keys(h, "alice", "enter", "enter")
    assert "Type a password" in screen(h)
    keys(h, "1", "enter", "2", "enter")
    assert "do not match" in screen(h)
    keys(h, "1", "enter")                                             # as short as you like


def test_hub_builds_plan_and_reprompts_invalid_values():
    h = hub.Hub(DISKS, firmware="uefi")
    configure(h)
    goto(h, "install"); keys(h, "enter", "yes", "enter")
    assert not h.done and "Type YES" in screen(h)                   # lowercase refused
    keys(h, "YES", "enter")
    p = h.plan
    assert h.done and (p.disk, p.filesystem, p.hostname, p.timezone, p.user.name) == \
        ("/dev/vda", "ext4", "myhost", "Europe/Paris", "alice")
    assert p.root_password is None and "sshd" not in p.services


def test_hub_layout_title_menu_info_footer():
    h = hub.Hub(DISKS, firmware="bios", network_status=lambda: "offline")
    goto(h, "timezone")
    text = screen(h)
    assert "yoiCore-linux installer - yoi-installer" in text.splitlines()[0]
    assert "Set up your yoiCore-linux installation" in text
    assert "> Timezone" in text and "┌─ Info" in text and "Timezone: UTC" in text
    assert "↑↓ move" in text.splitlines()[-1]
    styles = {op.style for op in h.draw()}
    assert {"title", "heading", "selected", "border", "panel_title", "footer"} <= styles


def test_hub_install_refused_until_required_entries_set():
    h = hub.Hub(DISKS)
    goto(h, "install"); keys(h, "enter")
    assert h.prompt is None and not h.done
    assert "Set first: Disk, User account" in screen(h)


def test_hub_passwords_never_drawn():
    h = hub.Hub(DISKS)
    goto(h, "user"); keys(h, "enter", "alice", "enter", "s3cr3t-pw")
    text = screen(h)
    assert "s3cr3t-pw" not in text and "•••••••••" in text
    keys(h, "enter", "s3cr3t-pw", "enter")
    goto(h, "root"); keys(h, "enter", "down", "enter", "rootpw1", "enter", "rootpw1", "enter")
    assert h.settings.root_password == "rootpw1"
    for key in [e[0] for e in hub.ENTRIES]:
        goto(h, key)
        assert "s3cr3t-pw" not in screen(h) and "rootpw1" not in screen(h)


def test_hub_esc_keeps_value_and_abort_cancels():
    h = hub.Hub(DISKS)
    goto(h, "keymap"); keys(h, "enter", "down", "esc")
    assert h.settings.keymap == "us" and h.prompt is None
    keys(h, "esc")                                   # Esc in the menu goes to Abort
    assert hub.ENTRIES[h.cursor][0] == "abort"
    keys(h, "enter")
    assert h.done and h.plan is None
    with pytest.raises(hub.Cancelled):
        hub.run(h, lambda _h: None)


def test_hub_ssh_and_single_disk_default():
    h = hub.Hub(DISKS[:1])
    assert h.settings.disk == "/dev/vda"
    goto(h, "ssh"); keys(h, "enter", "down", "enter")
    goto(h, "user"); keys(h, "enter", "bob", "enter", "secret1", "enter", "secret1", "enter")
    assert {"sshd", "chronyd"} <= set(h.build_plan().services)


def test_hub_search_no_match():
    h = hub.Hub(DISKS)
    goto(h, "locale"); keys(h, "enter", "/", "zzz")
    assert "(no match)" in screen(h)
    keys(h, "enter")                                 # nothing to pick: stays open
    assert h.prompt is not None
    keys(h, "esc", "esc")
    assert h.prompt is None and h.settings.locale == "en_US.UTF-8"


def test_network_status(tmp_path):
    net = tmp_path / "sys/class/net"
    for name, state in (("lo", "unknown"), ("eth0", "up"), ("wlan0", "down")):
        (net / name).mkdir(parents=True)
        (net / name / "operstate").write_text(state + "\n")
    assert disks.network_status(tmp_path) == "connecting (eth0)..."      # no address yet
    (tmp_path / "proc/net").mkdir(parents=True)
    (tmp_path / "proc/net/route").write_text(
        "Iface\tDestination\tGateway\tFlags\tRefCnt\tUse\tMetric\tMask\n"
        "eth0\t0002000A\t00000000\t0001\t0\t0\t0\t00FFFFFF\n"
        "eth0\t00000000\t0202000A\t0003\t0\t0\t0\t00000000\n")
    assert disks.network_status(tmp_path) == "connected (eth0)"
    assert disks.network_status(tmp_path / "none") == "offline"


def test_cli_interactive_cancel_runs_nothing(monkeypatch):
    monkeypatch.setattr("yoi_installer.disks.list_disks", lambda: DISKS)
    monkeypatch.setattr("yoi_installer.disks.firmware_mode", lambda: "uefi")
    calls = []

    class SpyExecutor:
        def execute(self, *a, **k):
            calls.append(a)

    def runner(h):
        goto(h, "abort"); h.handle("enter")
    rc = cli.main([], runner=runner, executor=SpyExecutor(), out=io.StringIO())
    assert rc == 1 and calls == []


def test_ctrl_c_in_the_menu_leaves(monkeypatch):
    monkeypatch.setattr("yoi_installer.disks.list_disks", lambda: DISKS)

    def runner(h):
        raise KeyboardInterrupt
    out = io.StringIO()
    assert cli.main([], runner=runner, out=out) == 1 and "nothing was changed" in out.getvalue()


def test_cli_interactive_install_dry_run(monkeypatch):
    monkeypatch.setattr("yoi_installer.disks.list_disks", lambda: DISKS)
    monkeypatch.setattr("yoi_installer.disks.firmware_mode", lambda: "bios")

    def runner(h):
        configure(h)
        goto(h, "install"); keys(h, "enter", "YES", "enter")
    out = io.StringIO()
    rc = cli.main(["--dry-run"], runner=runner, out=out)
    assert rc == 0 and "grub-install --target=i386-pc /dev/vda" in out.getvalue()
    assert "secret1" not in out.getvalue()


def test_every_language_has_its_charmap(tmp_path):
    lines = {"aa_ER UTF-8", "ca_ES.UTF-8@valencia UTF-8", "be_BY@latin UTF-8", "vi_VN UTF-8"}
    supported = tmp_path / "SUPPORTED"
    supported.write_text("\n".join([*lines, "fr_FR ISO-8859-1"]))
    found = [name for name in hub.locales(supported) if name not in hub.LOCALES]
    assert {f"{name} {steps._charset(name)}" for name in found} == lines
    assert steps._charset("en_US.UTF-8") == "UTF-8"


def test_restart_after_the_countdown_or_not(monkeypatch):
    ran, slept = [], []
    monkeypatch.setattr("subprocess.run", lambda argv, **k: ran.append(argv))
    monkeypatch.setattr("time.sleep", slept.append)
    cli.restart(io.StringIO(), seconds=3)
    assert ran == [["reboot"]] and slept == [1, 1, 1]

    def ctrl_c(_):
        raise KeyboardInterrupt
    monkeypatch.setattr("time.sleep", ctrl_c)
    out = io.StringIO()
    cli.restart(out)
    assert len(ran) == 1 and "Type reboot" in out.getvalue()


# --- CLI --------------------------------------------------------------------------------------------------------

def test_cli_answers_dry_run(capsys):
    out = io.StringIO()
    rc = cli.main(["--answers", str(EXAMPLE), "--dry-run"], out=out)
    assert rc == 0
    assert "grub-install" in out.getvalue()


def test_cli_answers_requires_typed_yes():
    class SpyExecutor:
        def execute(self, *a, **k):
            raise AssertionError("must not run")
    out = io.StringIO()
    rc = cli.main(["--answers", str(EXAMPLE)], executor=SpyExecutor(),
                  stdin=io.StringIO("yes\n"), out=out)
    assert rc == 1 and "Cancelled" in out.getvalue()


def test_cli_invalid_answers(tmp_path):
    p = tmp_path / "a.toml"
    p.write_text('[disk]\ndevice = "/dev/vda"\n')
    assert cli.main(["--answers", str(p), "--dry-run"], out=io.StringIO()) == 2


# --- U-INS-8: unattended test installs (serial console, SSH key) -------------------------

def test_kernel_cmdline_written_before_grub_mkconfig():
    s = steps.build_steps(make_plan(kernel_cmdline="console=tty0 console=ttyS0,115200"))
    titles = [x.title for x in s]
    w = next(x for x in s if x.kind == "write" and x.path.endswith("etc/default/grub"))
    assert w.append and 'GRUB_CMDLINE_LINUX="console=tty0 console=ttyS0,115200"' in w.content
    assert titles.index(w.title) < titles.index("Write GRUB configuration")
    getty = next(x for x in s if x.kind == "write" and x.path.endswith("etc/inittab"))
    assert getty.append and "ttyS0" in getty.content


def test_no_kernel_cmdline_by_default():
    s = steps.build_steps(make_plan())
    assert not any(x.kind == "write" and x.path.endswith("inittab") for x in s)
    assert not any(x.kind == "write" and "GRUB_CMDLINE_LINUX" in x.content for x in s)


def test_grub_theme_set_before_grub_mkconfig():
    """app-misc/yoicore-branding installs the theme; the installer selects it."""
    s = steps.build_steps(make_plan())
    titles = [x.title for x in s]
    w = next(x for x in s if x.kind == "write" and 'GRUB_THEME=' in x.content)
    assert w.append and w.path.endswith("etc/default/grub")
    assert 'GRUB_THEME="/usr/share/grub/themes/yoicore/theme.txt"' in w.content
    assert titles.index(w.title) < titles.index("Write GRUB configuration")


@pytest.mark.parametrize("bad", ['quiet"; rm -rf /', "a\nb", "$(reboot)"])
def test_kernel_cmdline_rejects_shell_syntax(bad):
    with pytest.raises(PlanError, match="kernel_cmdline"):
        make_plan(kernel_cmdline=bad)


def test_ssh_keys_installed_and_sshd_enabled():
    key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExample tester@host"
    s = steps.build_steps(make_plan(ssh_authorized_keys=(key,)))
    w = next(x for x in s if x.kind == "write" and x.path.endswith(".ssh/authorized_keys"))
    assert w.path == "/mnt/yoicore/home/tester/.ssh/authorized_keys"
    assert w.content == key + "\n" and w.mode == 0o600
    a = argvs(s)
    assert ("chroot", "/mnt/yoicore", "chown", "-R", "tester:tester", "/home/tester/.ssh") in a
    assert ("chroot", "/mnt/yoicore", "rc-update", "add", "sshd", "default") in a


def test_ssh_key_validation():
    with pytest.raises(PlanError, match="ssh"):
        make_plan(ssh_authorized_keys=("not a key",))


def test_answers_new_keys(tmp_path):
    p = answers.plan_from_dict({
        "disk": {"device": "/dev/vda"},
        "boot": {"firmware": "bios", "kernel_cmdline": "console=ttyS0,115200"},
        "user": {"name": "tester", "password_hash": HASH,
                 "ssh_authorized_keys": ["ssh-ed25519 AAAAC3Nza tester@host"]},
    })
    assert p.kernel_cmdline == "console=ttyS0,115200"
    assert p.ssh_authorized_keys == ("ssh-ed25519 AAAAC3Nza tester@host",)


def test_hub_long_summary_lines_wrap_inside_panel():
    h = hub.Hub(DISKS[:1])
    goto(h, "user"); keys(h, "enter", "alice", "enter", "secret1", "enter", "secret1", "enter")
    goto(h, "install")
    w = 80
    text = hub.text_screen(h.draw(w, 30), w, 30)
    assert all(len(line) <= w for line in text)
    joined = "\n".join(text)
    assert "rest root" in joined.replace("\n", " ") or "root" in joined
    layout = [i for i, line in enumerate(text) if "Layout:" in line][0]
    assert "│" in text[layout + 1] and text[layout + 1].rstrip().endswith("│")


# --- C51/C54: desktop from the yoiCore binhost -------------------------------------------------

def _titles(plan):
    return [s.title for s in steps.build_steps(plan)]


def test_desktop_advina_steps():
    plan = answers.plan_from_dict({
        "disk": {"device": "/dev/vda"},
        "user": {"name": "tester", "password_hash": "$6$x$y"},
        "desktop": {"name": "advina"},
    }, detect_firmware=lambda: "uefi")
    assert plan.desktop == "advina" and "advina" in plan.summary()
    st = steps.build_steps(plan)
    yoi = [s.argv[2:] for s in st if s.argv[2:3] == ("yoi",)]
    assert yoi == [("yoi", "refresh"), ("yoi", "--yes", "install", "@yoicore-desktop")]
    assert titles_dns_before(st)
    titles = [s.title for s in st]
    assert titles.index("Install the desktop advina (@yoicore-desktop)") < titles.index("Write GRUB configuration")
    for svc in ("dbus", "seatd", "greetd", "NetworkManager", "bluetooth", "power-profiles-daemon"):
        assert f"Enable service {svc}" in titles
    # C69: one network manager only, and the user may add Wi-Fi networks
    assert "Enable service dhcpcd" not in titles
    assert {"Enable service sysklogd", "Enable service chronyd"} <= set(titles)
    assert any("plugdev" in s.argv[-2] for s in st if s.argv[-1:] == ("tester",))
    cfg = [s for s in st if s.title == "Set the login screen (greetd)"][0]
    assert "advina-compositor --greeter" in cfg.content


@pytest.mark.parametrize("locale, desktop, package, file", [
    ("ja_JP.UTF-8", "kde", "app-i18n/fcitx-anthy", "etc/xdg/kwinrc"),
    ("zh_CN.UTF-8", "sway", "app-i18n/fcitx-chinese-addons", "etc/profile.d/input-method.sh"),
    ("ko_KR.UTF-8", "gnome", "app-i18n/ibus-hangul", None),
    ("fr_FR.UTF-8", "kde", None, None)])
def test_input_method_of_the_language(locale, desktop, package, file):
    st = steps.build_steps(make_plan(desktop=desktop, locale=locale))
    install = next(s.argv for s in st if s.title.startswith("Install the desktop"))
    assert [a for a in install if a.startswith("app-i18n/")][-1:] == ([package] if package else [])
    paths = [str(s.path) for s in st if s.path]
    assert any(p.endswith(file) for p in paths) if file else not any("input-method" in p for p in paths)


SETS = HERE.parents[1] / "repo/yoicore/sets"


@pytest.mark.skipif(not SETS.is_dir(), reason="the source archive has no recipes")
@pytest.mark.parametrize("name", [d for d in DESKTOPS if d not in ("none", "advina")])
def test_desktop_sets_and_login_screens(name):
    """The set exists and brings the login screen and the services that are enabled."""
    def members(s):
        for line in (SETS / s).read_text().split("\n"):
            if line.startswith("@"):
                yield from members(line[1:])
            elif line and not line.startswith("#"):
                yield line

    atoms = set(members(f"yoicore-desktop-{name}"))
    st = steps.build_steps(make_plan(desktop=name))
    wanted = (f"@yoicore-desktop-{name}", "@yoicore-hardware", "sys-apps/flatpak")
    assert any(s.argv[-3:] == wanted for s in st)
    unpack = next(s for s in st if s.title == "Unpack the system and start the download of the desktop")
    assert unpack.beside[-4:] == ("/mnt/yoicore/var/cache/yoi/pkgs", *wanted)
    # installkernel may make an initramfs in the chroot, only while packages are installed.
    around = [i for i, s in enumerate(st) if steps.CHROOT_CHECK in f"{s.path} {s.argv}"]
    assert [i + 1 for i in around[:1]] == [i - 1 for i in around[1:]] == [
        i for i, s in enumerate(st) if "@yoicore-hardware" in s.argv]
    services = {s.argv[-2] for s in st if "rc-update" in s.argv}
    conf = {s.path.removeprefix("/mnt/yoicore/"): s.content for s in st if s.kind == "write"}
    assert {"dbus", "elogind", "NetworkManager", "bluetooth", "power-profiles-daemon"} <= services
    assert "dhcpcd" not in services
    assert {"ufw", "avahi-daemon", "cupsd", "ipp-usb", "zram-init", "cronie"} <= services
    # A system with the first set keeps the driver of NVIDIA; the installer takes the other without a card.
    driver, common = "x11-drivers/nvidia-drivers", set(members("yoicore-hardware-common"))
    assert common < set(members("yoicore-hardware")) and driver in set(members("yoicore-hardware")) - common
    assert "@yoicore-daily" in (SETS / "yoicore-hardware-common").read_text()
    st = steps.build_steps(make_plan(desktop=name, nvidia=False))
    assert any(s.argv[-3:] == (wanted[0], "@yoicore-hardware-common", wanted[2]) for s in st)
    assert {"net-misc/networkmanager", "net-wireless/bluez", "sys-auth/elogind",
            "sys-power/power-profiles-daemon"} <= atoms
    # Members of "input" read all that is typed: only login screens, never the user.
    assert {s.argv[-1] for s in st if "usermod" in s.argv and "input" in s.argv[-2]} <= {"greetd", "cosmic-greeter"}
    login = DESKTOPS[name][1]
    package = {"greetd": "gui-libs/greetd-openrc", "gdm": "gnome-base/gdm",
               "sddm": "gui-apps/sddm", "lightdm": "x11-misc/lightdm",
               "cosmic-greeter": "cosmic-base/cosmic-greeter"}[login]
    assert package in atoms
    if login == "cosmic-greeter":
        assert {"seatd", "greetd", "cosmic-greeter-daemon"} <= services
        assert "cosmic-greeter-start" in conf["etc/greetd/config.toml"]
    elif login == "greetd":
        assert {"seatd", "greetd"} <= services and "display-manager" not in services
        assert "gui-apps/tuigreet" in atoms and "tuigreet" in conf["etc/greetd/config.toml"]
    else:
        assert "display-manager" in services and "greetd" not in services
        assert "gui-libs/display-manager-init" in atoms
        assert f'DISPLAYMANAGER="{login}"' in conf["etc/conf.d/display-manager"]


@pytest.mark.skipif(not SETS.is_dir(), reason="the source archive has no recipes")
def test_advina_without_a_card_of_nvidia_is_the_same_but_for_the_driver():
    st = steps.build_steps(make_plan(desktop="advina", nvidia=False))
    install = next(s.argv for s in st if s.title.startswith("Install the desktop"))
    listed = [line for line in (SETS / "yoicore-desktop").read_text().split("\n") if line and line[0] != "#"]
    assert [a.replace("hardware-common", "hardware") for a in install[-3:]] == listed


def test_nvidia_card(tmp_path):
    assert not disks.nvidia_card(tmp_path)
    for i, (vendor, kind) in enumerate([("0x10de", "0x040300"), ("0x8086", "0x030000")]):
        (d := tmp_path / f"sys/bus/pci/devices/{i}").mkdir(parents=True)
        (d / "vendor").write_text(vendor + "\n")
        (d / "class").write_text(kind + "\n")
    assert not disks.nvidia_card(tmp_path)      # its sound part alone, or another card
    (tmp_path / "sys/bus/pci/devices/0/class").write_text("0x030200\n")     # a laptop's second card
    assert disks.nvidia_card(tmp_path)


def test_session_files_with_another_name():
    def conf(name):
        return {s.path: s.content for s in steps.build_steps(make_plan(desktop=name)) if s.kind == "write"}
    assert "user-session=LXDE\n" in conf("lxde")["/mnt/yoicore/etc/lightdm/lightdm.conf.d/50-yoicore.conf"]
    assert conf("dms")["/mnt/yoicore/var/cache/tuigreet/lastsession-path"].endswith("/niri-dms.desktop")
    assert set(steps.SESSIONS) <= set(DESKTOPS)


def test_desktop_none_by_default_in_answers():
    plan = answers.load(EXAMPLE, detect_firmware=lambda: "bios")
    assert plan.desktop == "none"
    assert not any("@yoicore-desktop" in s.argv for s in steps.build_steps(plan))
    titles = _titles(plan)
    assert "Enable service elogind" in titles
    assert "Enable service dhcpcd" in titles and "Enable service NetworkManager" not in titles


def test_desktop_invalid():
    with pytest.raises(PlanError, match="desktop"):
        answers.plan_from_dict({"disk": {"device": "/dev/vda"},
                                "user": {"name": "t", "password_hash": "$6$x$y"},
                                "desktop": {"name": "windows"}}, detect_firmware=lambda: "uefi")


def test_hub_offers_kde_by_default():
    assert hub.Settings().desktop == "kde"
    assert ("desktop", "Desktop") in hub.ENTRIES


def titles_dns_before(st):
    titles = [s.title for s in st]
    return titles.index("Copy the network's DNS settings") < \
        titles.index("Install the desktop advina (@yoicore-desktop)")


def test_hub_desktop_needs_network():
    h = hub.Hub(disks=[], network_status=lambda: "offline")
    assert h.settings.desktop == "kde" and "needs Internet" in h.value("desktop")
    h.settings.disk, h.settings.user_name, h.settings.user_password = "/dev/vda", "ana", "x"
    assert h.build_plan().desktop == "none"
    goto(h, "install"); keys(h, "enter")
    assert "NO DESKTOP" in " ".join(screen(h).split())
    h.network_status = lambda: "connected (eth0)"       # the cable was only slow
    assert h.build_plan().desktop == "kde" and h.value("desktop") == "kde"
    h.network_status = lambda: "offline"
    h._open_desktop()
    assert "No network" in h.message
    h = hub.Hub(disks=[], network_status=lambda: "connected (eth0)")
    assert h.settings.desktop == "kde"
    assert h.build_plan  # plan is built from settings


def test_hub_network_texts():
    h = hub.Hub(DISKS, network_status=lambda: "offline")
    goto(h, "network")
    assert "Wi-Fi: press Enter" in screen(h, 80)
    goto(h, "desktop")
    assert "Downloaded during the installation" in screen(h)
    h = hub.Hub(DISKS, network_status=lambda: "connected (eth0)")
    goto(h, "network")
    assert "Wi-Fi" not in screen(h)


NETWORKS = """\
                               Available networks
--------------------------------------------------------------------------------
      Network name                      Security            Signal
--------------------------------------------------------------------------------
  \x1b[1;90m> \x1b[0m  Home 5G                           psk                 ****
      Caf\u00e9                              open                **\x1b[1;90m**\x1b[0m
      Office                            8021x               *\x1b[1;90m***\x1b[0m
"""


def test_wifi_from_the_menu(monkeypatch, tmp_path):
    from yoi_installer import wifi
    found = wifi.parse_networks(NETWORKS)
    assert found == [("Home 5G", "psk"), ("Caf\u00e9", "open"), ("Office", "8021x")]
    assert wifi.adapter(tmp_path) is None
    (tmp_path / "sys/class/net/wlp2s0/phy80211").mkdir(parents=True)
    assert wifi.adapter(tmp_path) == "wlp2s0"

    scans = []
    monkeypatch.setattr(wifi, "scan", lambda iface, again: scans.append(again) or found)
    monkeypatch.setattr(wifi, "wait_online", lambda status: True)
    monkeypatch.setattr(wifi, "connect", lambda iface, ssid, pw: (ssid, pw) == ("Home 5G", "good password"))
    h = hub.Hub(DISKS, network_status=lambda: "offline", wifi_adapter=lambda: None)
    goto(h, "network"); keys(h, "enter")
    assert "No Wi-Fi card" in h.message and h.prompt is None
    h.wifi_adapter = lambda: "wlan0"
    keys(h, "enter", "enter", *"wrong password", "enter")
    assert "Cannot connect" in screen(h) and h.settings.wifi is None
    keys(h, *"good password", "enter")
    assert h.prompt is None and h.message == "Connected to Home 5G."
    assert h.settings.wifi == ("Home 5G", "good password") and h.settings.desktop == "kde"
    assert "good password" not in screen(h)

    # A hidden network: its name is typed; without a password it is open.
    monkeypatch.setattr(wifi, "connect", lambda iface, ssid, pw: ssid == "Secret")
    keys(h, "enter", "down", "down", "down")
    assert "[Hidden network]" in screen(h)
    keys(h, "enter", *"Secret", "enter", *"long password", "enter")
    assert h.settings.wifi == ("Secret", "long password") and h.settings.wifi_hidden
    found.clear()
    keys(h, "enter")
    assert "No Wi-Fi network found" in screen(h)
    keys(h, "enter", *"Secret", "enter", "enter")
    assert h.settings.wifi == ("Secret", None)


def test_wifi_is_kept_after_esc_and_asked_after_a_restart(monkeypatch):
    from yoi_installer import wifi
    asked, left = [], threading.Event()
    monkeypatch.setattr(wifi, "scan", lambda iface, again: [("Home", "psk")])
    monkeypatch.setattr(wifi, "connect", lambda *a: left.wait(5))
    monkeypatch.setattr(wifi, "wait_online", lambda status: asked.append(1) or True)
    h = hub.Hub(DISKS, network_status=lambda: "connected (wlan0)", wifi_adapter=lambda: "wlan0")
    configure(h)
    assert "Choose your Wi-Fi again" in " ".join(text for text, _ in h.info("install"))
    goto(h, "network"); keys(h, "enter", "enter", *"good password")
    h.handle("enter"); h.handle("esc")
    left.set()
    end = time.monotonic() + 5
    while not asked and time.monotonic() < end:
        time.sleep(0.01)
    assert h.job is None and h.settings.wifi == ("Home", "good password")
    assert "Choose your Wi-Fi again" not in " ".join(text for text, _ in h.info("install"))


def test_wifi_kept_on_the_installed_system():
    def conf(**kw):
        st = steps.build_steps(make_plan(**kw))
        return st, [s for s in st if s.title == "Keep the Wi-Fi network"]
    st, [nm] = conf(desktop="kde", wifi=("a;b", " p\\w12345"))
    assert "ssid=97;59;98;\n" in nm.content and "psk=\\sp\\\\w12345\n" in nm.content and nm.mode == 0o600
    st, [iwd] = conf(desktop="none", wifi=("a", None))
    assert "/var/lib/iwd" in iwd.argv and "Enable service iwd" in [s.title for s in st]
    assert "hidden" not in nm.content
    assert "\nhidden=true\n" in conf(desktop="kde", wifi=("a", None), wifi_hidden=True)[1][0].content
    assert conf(desktop="kde")[1] == []


def test_screen_repaints_without_a_key(monkeypatch):
    """The network comes up while the user waits: the screen shows it."""
    import curses
    from yoi_installer import screen as tui
    h = hub.Hub(DISKS, network_status=lambda: "offline")
    seen = []

    class Win:
        def timeout(self, ms):
            self.wait = ms

        def get_wch(self):
            assert self.wait > 0        # else it blocks until a key is pressed
            h.done = len(seen) == 2
            raise curses.error("no input")

        def __getattr__(self, name):
            return lambda *args: None

    monkeypatch.setattr(curses, "curs_set", lambda n: None)
    monkeypatch.setattr(tui, "init_styles", dict)
    monkeypatch.setattr(tui, "paint", lambda *args: seen.append(h.network_status()))
    tui._loop(Win(), h)
    assert len(seen) == 2


def test_unpack_from_squashfs():
    plan = answers.load(EXAMPLE, detect_firmware=lambda: "bios")
    unpack = [s for s in steps.build_steps(plan) if s.title == "Unpack the system"][0]
    assert unpack.argv[0] == "unsquashfs" and str(plan.rootfs).endswith(".squashfs")


def test_signature_checked_only_when_signed(tmp_path):
    plan = answers.load(EXAMPLE, detect_firmware=lambda: "bios")
    plan.rootfs = str(tmp_path / "yoicore-rootfs.squashfs")
    sig = "Verify signature of the system image"
    assert sig not in [s.title for s in steps.build_steps(plan)]
    (tmp_path / "SHA256SUMS.asc").write_text("x")
    step = [s for s in steps.build_steps(plan) if s.title == sig][0]
    assert "/etc/yoi/gnupg" in step.argv


def test_the_medium_is_verified_before_the_disk_changes(tmp_path):
    (tmp_path / "SHA256SUMS.asc").write_text("x")
    titles = _titles(make_plan(desktop="kde", rootfs=tmp_path / "yoicore-rootfs.squashfs"))
    last = max(i for i, title in enumerate(titles) if title.startswith("Verify"))
    assert sum(t.startswith("Verify") for t in titles) == 2 and last < titles.index("Release the disk")


def test_layout_used_at_once_and_on_the_desktop(monkeypatch):
    calls = []
    monkeypatch.setattr(hub.subprocess, "run",
                        lambda argv, **kw: calls.append(argv) or type("R", (), {"returncode": 0}))
    h = hub.Hub(DISKS)
    h.settings.user_name, h.settings.user_password = "ana", "typed on us"
    h._set_keymap("fr_CH")
    assert calls == [["loadkeys", "fr_CH"]]
    assert h.settings.user_name == "ana" and h.settings.user_password is None and "user" in h.message
    out = {s.path: s.content for s in steps.xkb_steps(make_plan(keymap="fr_CH"), Path("/t"))}
    assert '"XkbLayout" "ch"' in out["/t/etc/X11/xorg.conf.d/00-keyboard.conf"]
    assert out["/t/etc/env.d/02keyboard"] == 'XKB_DEFAULT_LAYOUT="ch"\nXKB_DEFAULT_VARIANT="fr"\n'
    assert "sources=[('xkb','ch+fr')]" in out[
        "/t/usr/share/glib-2.0/schemas/90_yoicore-gnome.gschema.override"]
    assert "LayoutList=ch\nVariantList=fr\n" in out["/t/etc/xdg/kxkbrc"]
    assert steps.xkb_steps(make_plan(keymap="sunkeymap"), Path("/t")) == []
    assert set(steps.XKB) == set(hub.KEYMAPS)


# --- C96: encryption, and what a real installation showed --------------------------------------

def test_encrypted_root():
    plan = make_plan(encryption_password="open sesame", filesystem="btrfs", keymap="fr",
                     kernel_cmdline="console=ttyS0", disk="/dev/nvme0n1")
    st = steps.build_steps(plan)
    text = "\n".join(Executor.describe(s) for s in st)
    assert "open sesame" not in text + repr(plan) and "size=1GiB" in text
    luks = [s for s in st if s.argv[:1] == ("cryptsetup",)]
    assert [s.argv[1] for s in luks] == ["luksFormat", "open", "close"]
    assert all(s.secret and s.stdin == "open sesame" and s.argv[-1 if i == 0 else -2] == "/dev/nvme0n1p4"
               for i, s in enumerate(luks[:2]))
    a = argvs(st)
    assert a.index(("mount", "/dev/nvme0n1p3", "/mnt/yoicore/boot")) < \
        a.index(("mount", "/dev/nvme0n1p2", "/mnt/yoicore/boot/efi"))
    assert ("mkfs.btrfs", "-f", "-L", "yoicore", steps.CRYPT) in a
    fstab = next(s for s in st if s.kind == "fstab").fstab
    assert [(d, m) for d, m, *_ in fstab] == [(steps.CRYPT, "/"), (steps.CRYPT, "/home"), (steps.CRYPT, "/var/log"),
                                              (steps.CRYPT, "/var/lib/flatpak"), ("/dev/nvme0n1p3", "/boot"),
                                              ("/dev/nvme0n1p2", "/boot/efi")]
    grub = "".join(s.content for s in st if s.path and s.path.endswith("default/grub"))
    assert f'"rd.luks.uuid={plan.luks_uuid} rd.luks.name={plan.luks_uuid}=yoicore-root ' \
        'rd.luks.allow-discards rd.vconsole.keymap=fr console=ttyS0"' in grub
    assert "/boot/grub/themes" in grub
    assert not any("cryptsetup" in x or "dracut" in x for x in argvs(steps.build_steps(make_plan())))
    for bad in ("", "é"):
        with pytest.raises(PlanError, match="encryption|accents"):
            make_plan(encryption_password=bad)


def test_hub_encryption():
    h = hub.Hub(DISKS[:1])
    goto(h, "encryption"); keys(h, "enter", "down", "enter", "é", "enter")
    assert "accents" in screen(h)
    keys(h, "abc", "enter", "abc", "enter")
    assert h.settings.encryption_password == "abc" and h.value("encryption") == "yes"
    goto(h, "encryption"); keys(h, "enter", "up", "enter")
    assert h.settings.encryption_password is None


def test_the_live_medium_is_no_target():
    text = (HERE / "data/lsblk.json").read_text()
    assert "/dev/sda" not in [d.path for d in disks.parse_lsblk(text, medium=("/dev/sda1", "/dev/sda"))]


def test_every_entry_fits_a_small_console():
    text = screen(hub.Hub(DISKS), 80, 25)
    assert all(label in text for _, label in hub.ENTRIES)


def test_user_name_of_the_system_refused():
    h = hub.Hub(DISKS)
    goto(h, "user"); keys(h, "enter", "daemon" if hub._taken("daemon") else "root", "enter")
    assert h.settings.user_name is None and h.prompt.error


def test_layouts_known_on_the_desktop():
    assert set(hub.KEYMAPS) == set(steps.XKB)


def test_wifi_scan_does_not_wait_when_the_list_is_there(monkeypatch):
    from yoi_installer import wifi
    slept, answers_ = [], {"get-networks": NETWORKS, "show": "  Scanning   no\n"}
    monkeypatch.setattr(wifi, "_iwctl", lambda *a: (True, answers_.get(a[-1], "")))
    monkeypatch.setattr(wifi.time, "sleep", slept.append)
    assert len(wifi.scan("wlan0")) == 3 and slept == []
    ran = []
    monkeypatch.setattr(wifi.subprocess, "run", lambda argv, **kw: ran.append(argv))
    answers_["show"] = "Device wlan0 not found."
    assert len(wifi.scan("wlan0")) == 3 and ["rc-service", "iwd", "restart"] in ran


def test_executor_shows_steps_retries_and_logs(tmp_path, monkeypatch):
    monkeypatch.setattr("time.sleep", lambda s: None)
    lookups = []

    def lookup(*a):
        lookups.append(a)
        if len(lookups) < 3:
            raise OSError
    monkeypatch.setattr("socket.getaddrinfo", lookup)
    out, log = io.StringIO(), tmp_path / "log"
    out.isatty = lambda: True
    ex = Executor(log_path=log, out=out)
    flag = tmp_path / "flag"
    ex.execute([steps.run("Download", "sh", "-c", f"cat; echo no; [ -e {flag} ] || {{ touch {flag}; exit 1; }}",
                          stdin="typed ", tries=3)])
    assert "[1/1] Download" in out.getvalue() and "typed no" in log.read_text()
    assert "trying again" in log.read_text()
    assert len(lookups) == 3 and "waiting for the network" in out.getvalue()
    with pytest.raises(InstallError):
        ex.execute([steps.run("Check", "false", tries=3, network_wait=0)])
    assert len(lookups) == 3
    with pytest.raises(InstallError):
        ex.execute([steps.run("Bad", "sh", "-c", "echo why; exit 1")])
    assert "why" in ex.tail(12)


def test_a_command_beside_a_step(tmp_path, monkeypatch):
    ex, done = Executor(log_path=tmp_path / "log", out=io.StringIO()), tmp_path / "done"
    # Its failure is none of the step.
    ex.execute([steps.run("Unpack", "sleep", "0.5", beside=("sh", "-c", f"touch {done}; echo no; exit 1"))])
    assert done.exists() and "no" in ex.tail(2)
    # When the step ends, fails or is stopped, nothing goes on writing on the disk.
    started = []
    popen = subprocess.Popen
    monkeypatch.setattr(subprocess, "Popen", lambda *a, **k: started.append(popen(*a, **k)) or started[-1])
    ex.execute([steps.run("Unpack", "true", beside=("sleep", "60"))])
    assert [p.returncode for p in started] == [0, -9]
    started.clear()
    with pytest.raises(InstallError, match="exit 3"):
        ex.execute([steps.run("Unpack", "sh", "-c", "exit 3", beside=("sleep", "60"))])
    assert [p.returncode for p in started] == [3, -9]
    monkeypatch.setattr(ex, "_show", lambda *a: (_ for _ in ()).throw(KeyboardInterrupt))
    with pytest.raises(InstallError):
        ex.execute([steps.run("Unpack", "sleep", "60", beside=("sleep", "60"))])
    assert [p.returncode for p in started[2:]] == [-9, -9]


def test_failure_goes_back_to_the_menu(monkeypatch, tmp_path):
    monkeypatch.setattr("yoi_installer.disks.list_disks", lambda: DISKS)
    monkeypatch.setattr("os.geteuid", lambda: 0)
    monkeypatch.setattr(cli, "restart", lambda out: None)
    seen = []

    def runner(h):
        if not seen:
            configure(h)
        seen.append(h.settings.user_name)
        goto(h, "abort")
        assert ("Nothing has been written" in screen(h)) == (len(seen) == 1)
        goto(h, "install"); keys(h, "enter", "YES", "enter")
    ex = Executor(log_path=tmp_path / "log", out=io.StringIO(), uuid_of=lambda d: "u",
                  runner=lambda step: len(seen) == 1 and step.argv[0] == "sfdisk")
    monkeypatch.setattr(InstallPlan, "target", tmp_path / "t")
    rc = cli.main([], runner=runner, executor=ex, stdin=io.StringIO("\n"), out=io.StringIO())
    assert rc == 0 and seen == ["alice", "alice"]

    # On a terminal, an Enter from before the failure is not the answer.
    seen.clear()
    terminal, flushed = io.StringIO("\n"), []
    terminal.isatty = lambda: True
    monkeypatch.setattr("sys.stdin", terminal)
    monkeypatch.setattr("termios.tcflush", lambda fd, queue: flushed.append(terminal.tell()))
    assert cli.main([], runner=runner, executor=ex, out=io.StringIO()) == 0
    assert flushed == [0] and terminal.tell() == 1


def test_an_old_bios_gets_an_active_entry():
    def active(firmware):
        return any(steps.ACTIVATE in map(str, a) for a in argvs(steps.build_steps(make_plan(firmware=firmware))))
    assert active("bios") and not active("uefi")


def test_disk_by_id(tmp_path):
    link = tmp_path / "ata-DISK_1"
    link.symlink_to("/dev/vda")
    data = {"disk": {"device": str(link)}, "user": {"name": "tester", "password": "secret1"}}
    assert answers.plan_from_dict(data, detect_firmware=lambda: "uefi").disk == "/dev/vda"


def test_a_second_ctrl_c_does_not_stop_the_cleanup(tmp_path, monkeypatch):
    import os
    import signal
    ex, done = Executor(tmp_path / "log", out=io.StringIO()), []

    def apply(step):
        os.kill(os.getpid(), signal.SIGINT)
        done.append(step.title)
    monkeypatch.setattr(ex, "_apply", apply)
    before = signal.getsignal(signal.SIGINT)
    with pytest.raises(InstallError):
        ex.execute([steps.run("work", "true")], cleanup=[steps.run("one", "true"), steps.run("two", "true")])
    assert done[-2:] == ["one", "two"] and signal.getsignal(signal.SIGINT) == before
