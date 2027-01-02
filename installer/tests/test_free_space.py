# SPDX-License-Identifier: GPL-2.0-only
"""Installation beside another system (C108).  The last tests change a loop device made for them."""

import hashlib
import io
import json
import os
import shutil
import subprocess

import pytest

from test_installer import DISKS, HASH, argvs, configure, goto, keys, make_plan, screen
from yoi_installer import answers, cli, disks, hub, steps
from yoi_installer.executor import Executor, InstallError
from yoi_installer.plan import PlanError

MSR = "E3C9E316-0B5C-4DB8-817D-F92DF00215AE"
DATA = "EBD0A0A2-B9E5-4433-87C0-68B6B72699C7"
RECOVERY = "DE94BBA4-06D1-4D40-A16A-BFD50179D6AC"
GIB = 1024**3


def table(*parts, size=100 * GIB, sector=512, label="gpt"):
    """sfdisk --json; parts: (type, start, end) in bytes."""
    return json.dumps({"partitiontable": {
        "label": label, "id": "X", "device": "/dev/nvme0n1", "unit": "sectors",
        "firstlba": 34 if sector == 512 else 6, "lastlba": size // sector - (34 if sector == 512 else 6),
        "sectorsize": sector, "partitions": [
            {"node": f"/dev/nvme0n1p{i}", "start": a // sector, "size": (b - a) // sector, "type": t,
             "uuid": f"U{i}", "name": "Basic data partition"} for i, (t, a, b) in enumerate(parts, 1)],
    }}).encode()


ESP = (disks.GUID_ESP, 1024**2, 101 * 1024**2)


@pytest.mark.parametrize("sector", [512, 4096])
def test_largest_region_on_1_mib_boundaries(sector):
    # Two regions; the partitions around the largest one do not end on a boundary, nor come in order.
    text = table(ESP, (RECOVERY, 90 * GIB + 8192, 91 * GIB), (DATA, 20 * GIB, 40 * GIB + 4096), sector=sector)
    free = disks.parse_free_space(text)
    assert free.start * sector == 40 * GIB + 1024**2
    assert (free.start + free.size) * sector == 90 * GIB
    assert free.table == hashlib.sha256(text).hexdigest() and free.esps == ("/dev/nvme0n1p1",)
    assert free.kept[0] == "/dev/nvme0n1p1 Basic data partition (100 MiB)" and len(free.kept) == 3
    script = [dict(f.split("=") for f in line.split(", ")) for line in
              free.sfdisk_script(("a", "b", "c"), own_boot=True).splitlines()]
    end = free.start
    for part, size in zip(script, (GIB // 2, GIB, None)):
        assert int(part["start"]) == end and int(part["start"]) * sector % 1024**2 == 0
        assert size is None or int(part["size"]) * sector == size
        end += int(part["size"])
    assert end == free.start + free.size and [p["uuid"] for p in script] == ["a", "b", "c"]


def test_region_at_the_end_leaves_room_for_the_second_table():
    free = disks.parse_free_space(table(ESP))
    assert (free.start + free.size) * 512 == 100 * GIB - 1024**2


@pytest.mark.parametrize("text,why", [
    (table(ESP, label="dos"), "GPT"),
    (table((DATA, 1024**2, GIB)), "EFI system partition"),
    (table(ESP, (DATA, GIB, 100 * GIB - 1024**2)), "Shrink Volume"),
    (table(ESP, (DATA, 15 * GIB, 85 * GIB)), "0 GiB, 16 GiB are needed"),     # 30 GiB free, in two pieces
])
def test_refusals(text, why):
    assert why in disks.parse_free_space(text)


def test_space_held_by_an_earlier_yoicore():
    text = json.loads(table(ESP, (disks.GUID_ROOT_X86_64, GIB, 100 * GIB - 1024**2)))
    text["partitiontable"]["partitions"][1]["name"] = "yoicore-root"
    why = disks.parse_free_space(json.dumps(text).encode())
    assert "earlier yoiCore" in why and "/dev/nvme0n1p2 (99 GiB)" in why and "Shrink" not in why


def test_bios_and_unreadable_disk_refused(monkeypatch):
    monkeypatch.setattr(disks, "firmware_mode", lambda: "bios")
    assert "UEFI" in disks.free_space("/dev/null")
    monkeypatch.setattr(disks, "firmware_mode", lambda: "uefi")
    assert "cannot" not in disks.free_space("/dev/null") and "read" in disks.free_space("/dev/null")


FREE = disks.parse_free_space(table(ESP, (DATA, 20 * GIB, 40 * GIB)))


def test_answers():
    data = {"disk": {"device": "/dev/nvme0n1", "mode": "free-space"}, "user": {"name": "a", "password_hash": HASH}}
    load = dict(detect_firmware=lambda: "uefi", find_free=lambda d: FREE)
    assert answers.plan_from_dict(data, **load).free is FREE
    with pytest.raises(PlanError, match="needs UEFI"):
        answers.plan_from_dict(data | {"boot": {"firmware": "bios"}}, **load)
    with pytest.raises(PlanError, match="/dev/nvme0n1: no room"):
        answers.plan_from_dict(data, find_free=lambda d: "no room")
    data["disk"]["mode"] = "erase"
    assert answers.plan_from_dict(data, find_free=None).free is None
    data["disk"]["mode"] = "free"
    with pytest.raises(PlanError, match="mode must be"):
        answers.plan_from_dict(data)


def test_hub_offers_the_free_space():
    h = hub.Hub(DISKS, free_space=lambda d: FREE if d == "/dev/vda" else "Its table is too old.")
    configure(h)
    assert h.settings.disk == "/dev/vda" and h.settings.free is None        # the default: erase
    goto(h, "disk"); keys(h, "enter", "enter")
    assert "Erase the whole disk (ALL ITS DATA IS LOST)" in screen(h)       # the default
    keys(h, "down", "enter")
    assert "/dev/nvme0n1p1 Basic data" in screen(h)
    keys(h, "enter", "enter", "esc")
    assert h.settings.free is FREE                                          # Esc never means erase
    goto(h, "install")
    assert "ERASED" not in screen(h) and "Kept:" in screen(h, 80, 25) and "Created:" in screen(h, 80, 25)
    h.settings.firmware = "bios"
    assert "needs UEFI" in screen(h)
    h.settings.firmware = "uefi"
    keys(h, "enter")
    assert "keep its 2 partitions" in " ".join(screen(h).replace("│", " ").split()) and "ERASE" not in screen(h)
    keys(h, "YES", "enter")
    assert h.plan.free is FREE
    h.done = False
    goto(h, "disk"); keys(h, "enter", "down", "enter", "down")               # the other disk
    assert "Dual or triple boot: Its table" in " ".join(screen(h).replace("│", " ").split())
    keys(h, "enter")
    assert h.prompt and h.settings.disk == "/dev/vda"                       # not possible: asked again
    keys(h, "enter")
    assert h.settings.disk == "/dev/vdb" and h.settings.free is None and h.prompt is None
    assert "not possible now. Its table" in " ".join(screen(h).replace("│", " ").split())


@pytest.mark.parametrize("password", [None, "secret"])
def test_steps_name_the_new_partitions_only(password):
    plan = make_plan(disk="/dev/nvme0n1", free=FREE, encryption_password=password)
    st = steps.build_steps(plan)
    assert not any(a[0] == "wipefs" or a[:3] == ("sfdisk", "--wipe", "always") for a in argvs(st))
    esp, boot, root = (f"/dev/disk/by-partuuid/{u}" for u in plan.part_uuids)
    assert [a[-1] for a in argvs(st) if a[0].startswith("mkfs")] == \
        ([esp, boot, steps.CRYPT] if password else [esp, root])
    # The disk's own partitions: only given to the step that reads the EFI partition.
    assert [s.title for s in st if any("/dev/nvme0n1p" in a for a in s.argv)] == ["Look for other systems, for the boot menu"]


# --- a real disk: a loop device ---------------------------------------------------------------------

def sh(*argv, **kw):
    return subprocess.run(argv, check=True, capture_output=True, **kw).stdout


@pytest.fixture(params=[512, 4096])
def windows(request, tmp_path, monkeypatch):
    """A disk like the one of a new computer: EFI, MSR, Windows, free space, recovery."""
    needed = ("sfdisk", "losetup", "mkfs.vfat", "mkfs.btrfs", "mcopy", "cryptsetup")
    if os.geteuid() or not os.path.exists("/dev/loop-control") or not all(map(shutil.which, needed)):
        pytest.skip("needs root, loop devices and " + ", ".join(needed))
    image = tmp_path / "disk.img"
    with image.open("wb") as fh:
        fh.truncate(20 * GIB)
    loop = sh("losetup", "--find", "--show", "--partscan", "--sector-size", str(request.param), image,
              text=True).strip()
    links = []
    try:
        mib = 1024**2 // request.param
        end = 20 * 1024 - 40
        sh("sfdisk", loop, input=(
            "label: gpt\n"
            f'start={mib}, size={100 * mib}, type={disks.GUID_ESP}, name="EFI system partition", attrs="GUID:63"\n'
            f'start={101 * mib}, size={16 * mib}, type={MSR}, name="Microsoft reserved partition"\n'
            f'start={117 * mib}, size={64 * mib}, type={DATA}, name="Basic data partition"\n'
            f'start={end * mib}, size={32 * mib}, type={RECOVERY}, attrs="RequiredPartition GUID:63"\n').encode())
        # In place of udev.  partx: a kernel may have no driver for GPT.
        (tmp_path / "bin").mkdir()
        udevadm = tmp_path / "bin/udevadm"
        udevadm.write_text(f"""#!/bin/sh
partx --update {loop}
mkdir -p /dev/disk/by-partuuid
sfdisk --dump {loop} | sed -nE 's/^([^ ]+) : .*uuid=([^,]+).*/\\1 \\2/p' | while read -r dev uuid; do
	ln -sf "$dev" "/dev/disk/by-partuuid/$(echo "$uuid" | tr A-Z a-z)"
done
""")
        udevadm.chmod(0o755)
        monkeypatch.setenv("PATH", f"{tmp_path}/bin:{os.environ['PATH']}")
        monkeypatch.setattr(disks, "firmware_mode", lambda: "uefi")
        sh("partx", "--update", loop)
        sh("mkfs.vfat", "-F", "32", "-s", "1", f"{loop}p1") if request.param == 512 else sh("mkfs.vfat", f"{loop}p1")
        (tmp_path / "bootmgfw.efi").write_bytes(os.urandom(4096))
        sh("mmd", "-i", f"{loop}p1", "::EFI", "::EFI/Microsoft", "::EFI/Microsoft/Boot", "::EFI/Boot")
        for name in ("Microsoft/Boot/bootmgfw.efi", "Boot/bootx64.efi"):
            sh("mcopy", "-i", f"{loop}p1", tmp_path / "bootmgfw.efi", f"::EFI/{name}")
        for number, size in ((2, 16), (3, 64), (4, 32)):
            with open(f"{loop}p{number}", "wb") as fh:
                fh.write(os.urandom(size * 1024**2))
        yield loop
    finally:
        subprocess.run(["umount", "--recursive", tmp_path / "target"], capture_output=True)
        for link in os.scandir("/dev/disk/by-partuuid") if os.path.isdir("/dev/disk/by-partuuid") else ():
            if os.readlink(link.path).startswith(f"{loop}p"):
                os.unlink(link.path)
        sh("losetup", "--detach", loop)
        image.unlink()


def state(loop, partitions=(1, 2, 3, 4)):
    """What must not change: the table's lines and the bytes of the partitions."""
    sh("partx", "--update", loop)
    sh("sync")
    sh("blockdev", "--flushbufs", loop)
    lines = sh("sfdisk", "--dump", loop, text=True).splitlines()
    return ([x for x in lines if any(x.startswith(f"{loop}p{n} ") for n in partitions)],
            [hashlib.sha256(open(f"{loop}p{n}", "rb").read()).hexdigest() for n in partitions])


def executor(tmp_path):
    return Executor(log_path=tmp_path / "log", out=io.StringIO())


@pytest.mark.parametrize("filesystem,password", [("ext4", None), ("btrfs", None), ("btrfs", "secret")])
def test_windows_is_untouched(windows, tmp_path, filesystem, password):
    before = state(windows)
    assert len(before[0]) == 4 and 'attrs="GUID:63"' in before[0][0]
    dump = sh("sfdisk", "--dump", windows)
    plan = make_plan(disk=windows, free=disks.free_space(windows), filesystem=filesystem,
                     encryption_password=password, target=tmp_path / "target")
    st = steps.build_steps(plan)
    # Not here: device mapper and the vfat driver, which this test does not ask for.
    stop = "Open the encrypted disk" if password else "Mount EFI system partition"
    ex = executor(tmp_path)
    titles = [s.title for s in st]
    ex.execute(st[titles.index("Release the disk"):titles.index(stop)])     # no medium to verify here
    assert state(windows) == before
    new = json.loads(sh("sfdisk", "--json", windows))["partitiontable"]["partitions"][4:]
    assert [p["name"] for p in new] == (["esp", "yoicore-root"] if filesystem == "ext4" else ["esp", "boot", "yoicore-root"])
    types = [sh("blkid", "--probe", "--match-tag", "TYPE", "--output", "value", p["node"], text=True).strip() for p in new]
    assert types == ["vfat", *(["ext4"] if filesystem == "btrfs" else []), "crypto_LUKS" if password else filesystem]
    if not password:        # the kernel's name, for grub-probe
        assert sh("findmnt", "-nvo", "SOURCE", plan.target, text=True).strip() == new[-1]["node"]

    # A failed installation leaves the disk as it was, so the same choice works again.
    commands = steps.run("", "sh", "-c", steps.RELEASE, "sh", windows, plan.target), \
        steps.run("", "sh", "-c", steps.REMOVE_ADDED, "sh", windows, *plan.part_uuids)
    ex.execute(list(commands))
    assert sh("sfdisk", "--dump", windows) == dump and state(windows) == before
    assert disks.free_space(windows) == plan.free


def test_nothing_is_written_when_the_table_changed_or_overlaps(windows, tmp_path):
    from dataclasses import replace
    free = disks.free_space(windows)

    def add(free):
        step = next(s for s in steps.build_steps(make_plan(disk=windows, free=free)) if "Add part" in s.title)
        before, dump = state(windows), sh("sfdisk", "--dump", windows)
        with pytest.raises(InstallError):
            executor(tmp_path).execute([step])
        assert state(windows) == before and sh("sfdisk", "--dump", windows) == dump
    mib = 1024**2 // free.sector
    add(replace(free, start=free.start - mib))          # begins in Windows
    add(replace(free, size=free.size + mib))            # ends in the recovery partition
    sh("sfdisk", "--part-label", windows, "3", "renamed")
    add(free)
    assert "Nothing was written" in (tmp_path / "log").read_text()


def test_failure_puts_the_disk_back(windows, tmp_path, monkeypatch):
    """Through the program itself, with an answers file."""
    before, dump = state(windows), sh("sfdisk", "--dump", windows)
    (tmp_path / "x.squashfs").write_text("no system")
    (tmp_path / "SHA256SUMS").write_text(f"{hashlib.sha256(b'no system').hexdigest()}  x.squashfs\n")
    file = tmp_path / "a.toml"
    file.write_text(f'[disk]\ndevice = "{windows}"\nmode = "free-space"\nfilesystem = "ext4"\n[boot]\nfirmware = "uefi"\n'
                    f'[user]\nname = "tester"\npassword_hash = "{HASH}"\n[install]\ntarget = "{tmp_path}/target"\n'
                    f'[source]\nrootfs = "{tmp_path}/x.squashfs"\n')
    # Fails at the vfat driver or at the damaged system: after the formatting in both cases.
    assert cli.main(["--answers", str(file), "--yes", "--log", str(tmp_path / "log")], out=io.StringIO()) == 3
    log = (tmp_path / "log").read_text()
    assert "Format root (ext4)" in log and "cleanup:" not in log
    assert state(windows) == before and sh("sfdisk", "--dump", windows) == dump


def test_windows_entry(windows, tmp_path):
    # mount: the vfat driver may be missing here; the entry only needs to see the files.
    for name, body in (("mount", 'eval "dir=\\${$#}"; mcopy -s -i "$5" ::EFI "$dir"'),
                       ("umount", 'rm -r "$1/EFI"')):
        (tmp_path / "bin" / name).write_text(f"#!/bin/sh\n{body}\n")
        (tmp_path / "bin" / name).chmod(0o755)
    for name in ("ubuntu/shimx64.efi", "ubuntu/grubx64.efi", "yoiCore/grubx64.efi", "systemd/systemd-bootx64.efi",
                 "a'$(reboot)/grubx64.efi"):
        subprocess.run(["mmd", "-i", f"{windows}p1", f"::EFI/{name.split('/')[0]}"], capture_output=True,
                       stdin=subprocess.DEVNULL)
        sh("mcopy", "-i", f"{windows}p1", tmp_path / "bootmgfw.efi", f"::EFI/{name}")
    file = tmp_path / "35_other-systems"
    before = state(windows, (2, 3, 4))
    executor(tmp_path).execute([steps.run("entry", "sh", "-c", steps.OTHER_SYSTEMS, "sh", file, windows, f"{windows}p1")])
    assert state(windows, (2, 3, 4)) == before
    entry = sh(file, text=True)
    assert [x.split("'")[1] for x in entry.splitlines() if x.startswith("menuentry")] == \
        ["Windows", "Other Linux", "Ubuntu"] and "reboot" not in entry and "shim" not in entry
    assert "chainloader /EFI/ubuntu/grubx64.efi" in entry and "chainloader /EFI/Microsoft/Boot/bootmgfw.efi" in entry
    assert sh("blkid", "-o", "value", "-s", "UUID", f"{windows}p1", text=True).strip() in entry
    if shutil.which("grub-script-check"):
        sh("grub-script-check", input=entry, text=True)


def test_windows_on_another_disk(tmp_path):
    """Only an internal disk that is neither the target nor the medium; never a failure."""
    for name, body in (
            ("findmnt", "echo /dev/sdc1"),
            ("lsblk", """case "$*" in
    *--inverse*) printf '/dev/sdc1\n/dev/sdc\n' ;;
    *RM,TRAN*sdd) echo '1 ' ;;
    *RM,TRAN*sde) echo '0 usb' ;;
    *RM,TRAN*) echo '0 sata' ;;
    *) printf '/dev/%s\n' sda sdb sdc sdd sde sdf sdg ;;
esac"""),
            ("sfdisk", f"""printf '%s1 : start=1, size=1, type={disks.GUID_ESP}, uuid=A
%s2 : start=2, size=1, type={MSR}\n' $2 $2"""),
            ("mount", f'echo "$5" >> {tmp_path}/looked; mkdir -p "$6/EFI/Microsoft/Boot"; touch "$6/EFI/Microsoft/Boot/bootmgfw.efi"'),
            ("umount", 'rm -r "$1/EFI"'),
            ("blkid", 'case $5 in /dev/sdf1) echo AB-CD ;; /dev/sdg1) echo EF-01 ;; *) exit 2 ;; esac')):
        (tmp_path / name).write_text(f"#!/bin/sh\n{body}\n")
        (tmp_path / name).chmod(0o755)
    file = tmp_path / "35_other-systems"
    plan = make_plan(disk="/dev/sda", firmware="uefi")
    step = next(a for a in argvs(steps.build_steps(plan)) if steps.OTHER_SYSTEMS in a)
    env = {**os.environ, "PATH": f"{tmp_path}:{os.environ['PATH']}"}
    subprocess.run([*step[:4], file, *step[5:]], check=True, env=env)
    assert (tmp_path / "looked").read_text().split() == ["/dev/sdb1", "/dev/sdf1", "/dev/sdg1"]
    assert "--set=root AB-CD" in file.read_text()       # sdb1 has no UUID
    assert "menuentry 'Windows' " in file.read_text() and "menuentry 'Windows (sdg1)' " in file.read_text()
    assert not any(steps.OTHER_SYSTEMS in a for a in argvs(steps.build_steps(make_plan(firmware="bios"))))


def test_partition_number(windows, tmp_path):
    """The start entry of the firmware points to our EFI partition, not to that of Windows."""
    plan = make_plan(disk=windows, free=disks.free_space(windows))
    st = {s.title: s for s in steps.build_steps(plan)}
    executor(tmp_path).execute([st["Add partitions in the free space"]])
    log = tmp_path / "efibootmgr.log"
    for name, body in (("mountpoint", "exit 0"), ("efibootmgr", f'[ $# -eq 0 ] || echo "$@" >> {log}')):
        (tmp_path / "bin" / name).write_text(f"#!/bin/sh\n{body}\n")
        (tmp_path / "bin" / name).chmod(0o755)
    executor(tmp_path).execute([st["Start yoiCore before the other boot entries"]])
    assert f"--disk {windows} --part 5 --label yoiCore" in log.read_text()
