"""Exercise nix-darwin's generated preferences on temporary plists only."""
import json
import plistlib
import re
import subprocess
import tempfile
from pathlib import Path


def check_istat(system, expected):
    # Extract only data arguments. Never run the activation script as a test.
    script = (system / "activate").read_text()
    writes = re.findall(r"defaults write (com\.bjango\.\S+) (\S+) '(.*?</plist>)'", script, re.S)
    assert len(writes) == sum(map(len, expected.values()))
    with tempfile.TemporaryDirectory() as tmp:
        for domain in expected:
            assert re.fullmatch(r"com\.bjango\.istatmenus[.\w]*", domain)
            initial = {"Device": "local", "License": "local"}
            if "Profiles" in expected[domain]:
                initial["Profiles"] = "damaged"
            Path(tmp, domain + ".plist").write_bytes(plistlib.dumps(initial))

        for _ in range(2):
            for domain, key, xml in writes:
                assert key in expected[domain]
                subprocess.run(["/usr/bin/defaults", "write", Path(tmp, domain), key, xml], check=True)
            for domain, settings in expected.items():
                actual = plistlib.loads(subprocess.check_output(
                    ["/usr/bin/defaults", "export", Path(tmp, domain), "-"]))
                # A plist comparison distinguishes integer 1 from boolean true.
                wanted = dict(settings, Device="local", License="local")
                assert plistlib.dumps(actual) == plistlib.dumps(wanted), domain


def check_nolive(system):
    app = system / "Applications/NoLive.app"
    cli = system / "sw/bin/nolive"
    assert cli.samefile(app / "Contents/MacOS/nolive")
    subprocess.run(["/usr/bin/codesign", "--verify", "--strict", app], check=True)
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    assert info["CFBundleIdentifier"] == "io.nolive.app"
    version = info["CFBundleShortVersionString"]
    assert subprocess.check_output([cli, "--version"], text=True).strip() == f"nolive {version}"

    # A toolchain-dependent derivation will have a different path even if
    # it produces exactly the same bytes. Require a fixed-output package.
    package = app.resolve().parents[1]
    nar_hash = subprocess.check_output(["nix-store", "--query", "--hash", package], text=True)
    algorithm, digest = nar_hash.strip().split(":", 1)
    fixed = subprocess.check_output([
        "nix-store", "--print-fixed-path", "--recursive", algorithm, digest, f"nolive-{version}"
    ], text=True)
    assert package == Path(fixed.strip()), f"Unstable NoLive store path: {package}"

    agent = plistlib.loads((system / "user/Library/LaunchAgents/io.nolive.agent.plist").read_bytes())
    assert agent["Label"] == "io.nolive.agent" and agent["RunAtLoad"]
    assert agent["KeepAlive"] == {"SuccessfulExit": False}
    assert agent["LimitLoadToSessionType"] == ["Aqua"]
    assert str(cli.resolve()) in " ".join(agent["ProgramArguments"])
    result = subprocess.run([cli, "daemon", "--invalid-option"], capture_output=True, timeout=5)
    assert result.returncode == 2


snapshot = json.loads(Path("data/menu-bar/istat.json").read_text())
assert "Profiles" in snapshot["com.bjango.istatmenus.menubar.7"]
assert not any("com.bjango" in k for k in plistlib.loads(Path("data/menu-bar/aquilo.plist").read_bytes()))
for host in ("nauvis", "aquilo"):
    built = Path("result-darwin-" + host)
    check_istat(built, snapshot)
    check_nolive(built)
    print(f"{host} passed iStat preference and NoLive packaging checks")
