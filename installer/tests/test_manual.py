# SPDX-License-Identifier: GPL-2.0-only
"""Manual partitioning (C156).  One test formats the partitions of a loop device made for it."""

import json
import os
import subprocess
from dataclasses import replace

import pytest

from test_free_space import DATA, GIB, executor, sh, state, table, windows  # noqa: F401 (fixture)
from test_installer import DISKS, HASH, argvs, configure, goto, keys, make_plan, screen
from yoi_installer import answers, disks, hub, steps
from yoi_installer.plan import PlanError

MIB = 1024**2
LINUX = "0FC63DAF-8483-4772-8E79-3D69D8477DE4"
TABLE = table((disks.GUID_ESP, MIB, 513 * MIB), (LINUX, 513 * MIB, 1537 * MIB), (LINUX, 2 * GIB, 40 * GIB),
              (LINUX, 40 * GIB, 90 * GIB), (LINUX, 90 * GIB, 94 * GIB), (DATA, 94 * GIB, 95 * GIB))
FS = dict(zip("123456", ("vfat", "ext4", "", "ext4", "swap", "ntfs")))
N = "/dev/nvme0n1p"
MADE = disks.parse_manual(TABLE, lambda node: FS[node[-1]])
ALL = replace(MADE, uses={"/boot/efi": N + "1", "/boot": N + "2", "/": N + "3", "/home": N + "4", "swap": N + "5"},
              keep=frozenset({"/boot/efi", "/home"}))


def plan(manual=ALL, **kw):
    return make_plan(**{"disk": "/dev/nvme0n1", "filesystem": "btrfs", "manual": manual, **kw})


def test_only_the_chosen_partitions_are_written():
    st = steps.build_steps(plan())
    assert [a for a in argvs(st) if a[0].startswith(("mkfs", "mkswap", "wipefs"))] == [
        ("wipefs", "--all", N + "3", N + "2", N + "5"),
        ("mkfs.ext4", "-F", "-L", "boot", N + "2"),
        ("mkswap", "--label", "swap", N + "5"),
        ("mkfs.btrfs", "-f", "-L", "yoicore", N + "3")]
    assert not any(a[0] == "sfdisk" for a in argvs(st))
    assert not any("@home" in str(a) for a in argvs(st))
    fstab = next(s.fstab for s in st if s.kind == "fstab")
    assert (N + "4", "/home", "ext4", "noatime", 2) in fstab and (N + "5", "none", "swap", "sw", 0) in fstab
    # The EFI partition of another system: its own start file stays.
    grub = next(a for a in argvs(st) if "grub-install" in a)
    assert "--removable" not in grub and "--no-nvram" in grub
    boot = next(a for a in argvs(st) if steps.BOOT_ENTRY in a)
    assert boot[-2:] == ("U1", r"\EFI\yoiCore\grubx64.efi")
    assert next(a for a in argvs(st) if steps.OTHER_SYSTEMS in a)[-1] == N + "1"


def test_other_systems_on_the_shared_efi_partition(tmp_path):
    """It is mounted already, to write: the kernel refuses it a second time read-only."""
    for name, body in (("lsblk", ""), ("findmnt", ""), ("blkid", "echo AB-CD"), ("umount", 'rm -r "$1/EFI"'),
                       ("mount", 'case "$*" in *" ro "*) exit 32 ;; esac\nmkdir -p "$4/EFI/ubuntu"; touch "$4/EFI/ubuntu/grubx64.efi"')):
        (tmp_path / name).write_text(f"#!/bin/sh\n{body}\n")
        (tmp_path / name).chmod(0o755)
    file = tmp_path / "35_other-systems"
    subprocess.run(["sh", "-c", steps.OTHER_SYSTEMS, "sh", file, "/dev/vda", "/dev/vda1"], check=True,
                   env={**os.environ, "PATH": f"{tmp_path}:{os.environ['PATH']}"})
    assert "menuentry 'Ubuntu' " in file.read_text()


def test_formatted_home_and_efi():
    st = steps.build_steps(plan(replace(ALL, keep=frozenset()), filesystem="ext4", encryption_password="x"))
    made = [a[-1] for a in argvs(st) if a[0].startswith("mkfs")]
    assert made == [N + "1", N + "2", N + "4", steps.CRYPT]
    assert "--removable" in next(a for a in argvs(st) if "grub-install" in a)
    assert "NOT for /home and swap" in plan(encryption_password="x").summary()


def test_bios():
    bios = disks.parse_manual(table((disks.GUID_BIOS_BOOT, MIB, 2 * MIB), (LINUX, 2 * MIB, 50 * GIB)), lambda n: "")
    bios = replace(bios, uses={"/": N + "2"})
    st = steps.build_steps(plan(bios, filesystem="ext4", firmware="bios"))
    assert not any("boot/efi" in str(a) for a in argvs(st) if a[0] != "chroot")
    assert [e[1] for e in next(s.fstab for s in st if s.kind == "fstab")] == ["/"]
    assert [a for a in argvs(st) if "grub-install" in a][0][-1] == "/dev/nvme0n1"


def uses(**kw):
    return replace(ALL, **kw)


@pytest.mark.parametrize("manual,kw,why", [
    (uses(uses={}), {}, "choose a partition for /"),
    (uses(uses={"/": N + "3"}, keep=()), {}, "UEFI needs"),
    (uses(uses={"/": N + "3", "/boot/efi": N + "1"}, keep=()), {}, "btrfs needs .* /boot"),
    (uses(uses={"/": N + "3", "/boot/efi": N + "1"}, keep=()), {"filesystem": "ext4", "encryption_password": "x"},
     "encrypted disk needs"),
    (uses(uses=ALL.uses | {"/": N + "5"}), {}, "only have one use"),
    (uses(uses=ALL.uses | {"/": N + "9"}), {}, "not a partition of"),
    (uses(uses=ALL.uses | {"/var": N + "6"}), {}, "/var is not one of"),
    (uses(uses=ALL.uses | {"/": N + "6"}), {}, "too small for /"),
    (uses(uses=ALL.uses | {"/boot/efi": N + "6"}, keep=frozenset()), {}, "type EFI System"),
    (uses(uses=ALL.uses | {"/home": N + "6"}), {}, "/home cannot be kept"),
    (uses(keep=frozenset({"/"})), {}, "/ cannot be kept"),
    (ALL, {"firmware": "bios"}, "BIOS boot"),
])
def test_refusals(manual, kw, why):
    with pytest.raises(PlanError, match=why):
        plan(manual, **kw)


def test_mbr():
    text = json.loads(table(("5", GIB, 90 * GIB), ("83", 2 * GIB, 60 * GIB), label="dos"))
    made = disks.parse_manual(json.dumps(text).encode(), lambda n: "")
    assert [p.node for p in made.parts] == [N + "2"]        # the extended partition holds the others
    made = replace(made, uses={"/": N + "2"})
    assert not made.problem("bios", "")
    assert "1 MiB free" in replace(made, parts=(replace(made.parts[0], start=63 * 512),)).problem("bios", "")
    assert disks.parse_manual(b"", None).parts == ()


def test_answers():
    data = {"disk": {"device": "/dev/nvme0n1", "mode": "manual", "partitions": dict(ALL.uses),
                     "keep": ["/boot/efi", "/home"]}, "user": {"name": "a", "password_hash": HASH}}
    load = dict(detect_firmware=lambda: "uefi", find_parts=lambda d: MADE)
    assert answers.plan_from_dict(data, **load).manual == ALL
    data["disk"]["mode"] = "erase"
    with pytest.raises(PlanError, match="need mode"):
        answers.plan_from_dict(data, **load)
    data["disk"] |= {"mode": "manual", "partitions": "x"}
    with pytest.raises(PlanError, match="must be a table"):
        answers.plan_from_dict(data, **load)


def flat(h):
    return " ".join(screen(h).replace("│", " ").split())


def test_hub():
    found = [disks.parse_manual(b"", None)]
    h = hub.Hub(DISKS, partitions=lambda d: found[0])
    configure(h)
    goto(h, "disk"); keys(h, "enter", "enter", "down", "down", "enter")
    assert "[Change partitions]" in screen(h) and "/boot/efi (512 MiB" in flat(h)
    keys(h, "enter")
    argv, done = h.command
    assert argv == ["cfdisk", "/dev/vda"]
    found[0] = MADE
    done()
    assert h.partitioned and h.settings.disk is None        # chosen only with Done

    def use(row, label):
        keys(h, "home", *["pgup"] * 2, *["down"] * row, "enter")
        values = [o[1] for o in h.prompt.options]
        target = next(i for i, v in enumerate(values) if v.startswith(label))
        keys(h, "pgup", *["down"] * target, "enter")
    use(1, "/boot/efi, keep")
    use(2, "/boot, FORMAT")
    use(3, "/home, FORMAT")
    use(4, "/home, keep")           # takes it from the third
    use(3, "/, FORMAT")
    use(5, "swap")
    use(6, "swap")
    use(6, "Leave")
    keys(h, "enter", "esc")         # back to the list: what was chosen stays
    use(5, "swap")
    keys(h, "pgup", "up", "enter")
    assert h.settings.manual == ALL and h.settings.disk == "/dev/vda" and not h.message
    assert h.value("disk") == "/dev/vda (manual)" and "/home, kept" in flat(h)
    goto(h, "install")
    assert "FORMATTED:" in screen(h) and "ERASED" not in screen(h)
    keys(h, "enter")
    assert "Type YES to FORMAT /dev/nvme0n1p3, /dev/nvme0n1p2, /dev/nvme0n1p5 and install." in flat(h)
    keys(h, "esc")
    # The table changed outside of what was chosen: choose again.
    goto(h, "disk"); keys(h, "enter", "enter", "enter", "pgup", "enter")
    found[0] = replace(MADE, table="other")
    h.command[1]()
    assert h.settings.disk is None and h.settings.manual is None
    keys(h, "pgup", "up", "enter")
    assert "choose a partition for /" in h.message


def test_on_a_real_disk(windows, tmp_path):  # noqa: F811
    """EFI and the user's files kept beside Windows, the system made; the others untouched."""
    free = disks.free_space(windows)
    mib = MIB // free.sector
    sh("sfdisk", "--append", windows, input=(
        f"start={free.start}, size={1024 * mib}, type={LINUX}\n"
        f"start={free.start + 1024 * mib}, size={15 * 1024 * mib}, type={LINUX}\n"
        f"start={free.start + 16 * 1024 * mib}, size={64 * mib}, type={LINUX}\n"
        f"start={free.start + 17 * 1024 * mib}, size={64 * mib}, type={LINUX}\n").encode())
    sh("udevadm")
    sh("mkfs.ext4", "-q", f"{windows}p7")
    before = state(windows, (1, 2, 3, 4, 7))
    made = disks.read_manual(windows)
    assert made.part("/") is None and {p.node[-1]: p.fstype for p in made.parts}["1"] == "vfat"
    made = replace(made, uses={"/boot/efi": f"{windows}p1", "/boot": f"{windows}p5", "/": f"{windows}p6",
                               "/home": f"{windows}p7", "swap": f"{windows}p8"}, keep=frozenset({"/boot/efi", "/home"}))
    p = make_plan(disk=windows, manual=made, filesystem="btrfs", target=tmp_path / "target")
    st = steps.build_steps(p)
    titles = [s.title for s in st]
    ex = executor(tmp_path)
    ex.execute(st[titles.index("Release the disk"):titles.index("Mount root")])
    assert state(windows, (1, 2, 3, 4, 7)) == before
    assert [x.fstype for x in disks.read_manual(windows).parts][4:] == ["ext4", "btrfs", "ext4", "swap"]
    sh("sfdisk", "--part-label", windows, "3", "renamed")
    with pytest.raises(Exception):
        ex.execute([st[titles.index("Check that the partitions are still the same")]])


@pytest.mark.parametrize("owner,args", [(1001, "--uid 1001 --create-home"), (0, "--create-home"), (None, "--create-home")])
def test_user_of_a_kept_home(tmp_path, owner, args):
    (tmp_path / "stat").write_text("#!/bin/sh\n" + (f"echo {owner}" if owner is not None else "exit 1") + "\n")
    (tmp_path / "useradd").write_text('#!/bin/sh\necho "$@"\n')
    for f in ("stat", "useradd"):
        (tmp_path / f).chmod(0o755)
    create = next(s.argv for s in steps.build_steps(plan()) if s.title == "Create user tester")
    out = subprocess.run(create[2:], check=True, capture_output=True, text=True,
                         env={**os.environ, "PATH": f"{tmp_path}:{os.environ['PATH']}"}).stdout
    assert out.startswith(args + " --groups") and out.endswith(" tester\n")
