# SPDX-License-Identifier: GPL-2.0-only
"""Installer tests U-INS-1..7 (no disk is touched)."""

import io
from pathlib import Path

import pytest

from yoi_installer import answers, cli, disks, steps, tui
from yoi_installer.executor import Executor, InstallError
from yoi_installer.plan import InstallPlan, PlanError, User

HERE = Path(__file__).parent
EXAMPLE = HERE.parent / "examples/answers.toml"
HASH = "$6$yoicoretest$asIquwvpevJWg5UxvUa3Tudi35rhZytgoKw2pHdXXVGxlsK8kr6Y1Re7WBwPKxsVcSt6zvn4XX4lfyRc9QTB7."


def make_plan(**kw):
    base = dict(disk="/dev/vda", user=User("tester", password_hash=HASH))
    base.update(kw)
    return InstallPlan(**base).validate()


def argvs(step_list):
    return [s.argv for s in step_list if s.kind == "run"]


# --- U-INS-1: answers file ----------------------------------------------------------

def test_example_answers_file_loads():
    plan = answers.load(EXAMPLE, detect_firmware=lambda: "bios")
    assert plan.disk == "/dev/vda" and plan.filesystem == "ext4"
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
    ({"disk": {"device": "/dev/vda"}, "user": {"name": "tester", "password": "123"}},
     "at least 6"),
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


# --- U-INS-3, U-INS-4: filesystem and bootloader ------------------------------------------------

def test_ext4_steps():
    a = argvs(steps.build_steps(make_plan(filesystem="ext4")))
    assert ("mkfs.ext4", "-F", "-L", "yoicore", "/dev/vda3") in a
    assert not any(x[0] == "mkfs.btrfs" for x in a)


def test_btrfs_steps():
    s = steps.build_steps(make_plan(filesystem="btrfs"))
    assert ("mkfs.btrfs", "-f", "-L", "yoicore", "/dev/vda3") in argvs(s)
    fstab = next(x for x in s if x.kind == "fstab")
    assert fstab.fstab[0][2] == "btrfs" and "compress=zstd" in fstab.fstab[0][3]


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
    assert "sfdisk --wipe always /dev/vda <<< 'label: gpt" in text
    assert "UUID=<UUID of /dev/vda3>\t/\text4" in text
    assert text.index("wipefs") < text.index("mkfs.ext4") < text.index("tar --extract") \
        < text.index("grub-install") < text.index("umount --recursive")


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
    assert not any(x[0] == "tar" for x in seen)


# --- U-INS-7: wizard collects answers only -------------------------------------------------------------

class FakeUI:
    def __init__(self, answers_, confirm=True):
        self.answers = list(answers_)
        self.confirm = confirm
        self.messages = []

    def menu(self, text, items, default=None):
        v = self.answers.pop(0)
        assert v in [i[0] for i in items], (v, text)
        return v

    def input(self, text, default=""):
        return self.answers.pop(0)

    def password(self, text):
        return self.answers.pop(0)

    def yesno(self, text, default_no=False):
        self.summary = text
        return self.confirm

    def msg(self, text):
        self.messages.append(text)


DISKS = [disks.Disk("/dev/vda", 20 * 1024**3, "", False)]
FLOW = ["/dev/vda", "btrfs", "bad host!", "myhost", "Europe/Paris", "fr_FR.UTF-8", "fr",
        "Root", "alice", "secret1", "other", "secret1", "secret1"]


def test_wizard_builds_plan_and_reprompts_invalid_values():
    ui = FakeUI(FLOW)
    plan = tui.wizard(ui, DISKS, "uefi")
    assert (plan.disk, plan.filesystem, plan.hostname, plan.user.name) == \
        ("/dev/vda", "btrfs", "myhost", "alice")
    assert any("hostname" in m for m in ui.messages)
    assert any("user name" in m for m in ui.messages)
    assert any("do not match" in m for m in ui.messages)
    assert "ALL DATA WILL BE ERASED" in ui.summary
    assert ui.answers == []


def test_wizard_refusal_runs_nothing(monkeypatch):
    monkeypatch.setattr("yoi_installer.disks.list_disks", lambda: DISKS)
    monkeypatch.setattr("yoi_installer.disks.firmware_mode", lambda: "uefi")
    calls = []

    class SpyExecutor:
        def execute(self, *a, **k):
            calls.append(a)
    rc = cli.main([], ui=FakeUI(FLOW, confirm=False), executor=SpyExecutor(), out=io.StringIO())
    assert rc == 1 and calls == []


def test_wizard_no_disk():
    with pytest.raises(tui.Cancelled):
        tui.wizard(FakeUI([]), [], "bios")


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
