"""Build and verify local player and source archives without publishing."""
from hashlib import sha256
from pathlib import Path
import re
from tempfile import TemporaryDirectory
from xml.etree import ElementTree
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

root = Path(__file__).resolve().parents[1]
name = "WhatsTheProfit"
runtime = root / name
toc = runtime / (name + ".toc")
lines = toc.read_text(encoding="utf-8").splitlines()
versions = [line[12:].strip() for line in lines if line.startswith("## Version: ")]
if len(versions) != 1 or not re.fullmatch(r"\d+\.\d+\.\d+(?:-[a-z0-9.]+)?", versions[0]):
    raise ValueError("Set one approved version in the TOC")
version = versions[0]
for path, heading in [("CHANGELOG.md", "## " + version),
                      ("docs/release-notes.md", "# WhatsTheProfit " + version)]:
    if heading not in (root / path).read_text(encoding="utf-8").splitlines():
        raise ValueError("Version mismatch in " + path)

scripts = [line.strip().replace("\\", "/") for line in lines
           if line.strip() and not line.startswith("#")]
actual = {p.relative_to(runtime).as_posix() for p in runtime.rglob("*.lua")}
if set(scripts) != actual or len(actual) != len(scripts) or scripts[-1] != "Runtime.lua":
    raise ValueError("Check runtime TOC entries")
if any(Path(s).name in {"Probe.lua", "Core.lua", "Preview.lua"} for s in scripts):
    raise ValueError("Unexpected diagnostic file")
binding = ElementTree.parse(runtime / "Bindings.xml").find("Binding")
if binding is None or binding.get("name") != "WHATSTHEPROFIT_TOGGLE":
    raise ValueError("Missing key binding")
player = {s: (runtime / s).read_bytes() for s in [toc.name, "Bindings.xml", "Logo.tga", *scripts]}
player["LICENSE.txt"] = (runtime / "LICENSE.txt").read_bytes()
player["COPYING.txt"] = (root / "LICENSE").read_bytes()
if ("## X-License: GPL-3.0-only" not in lines or
        b"GPL-3.0-only" not in player["LICENSE.txt"] or
        b"Version 3, 29 June 2007" not in player["COPYING.txt"]):
    raise ValueError("Check GPL version and distribution notices")
if b"MIT License" not in player["Data/RecipeItems.lua"]:
    raise ValueError("Missing teaching item notice")

source = {}
for pattern in (".gitignore", "README.md", "CHANGELOG.md", "CONTRIBUTING.md",
                "LICENSE", "branding/WhatsTheProfit.png",
                "docs/*.md", "tools/*.py", "tests/*.lua", "diagnostics/**/*.lua",
                "diagnostics/**/*.toc"):
    for path in root.glob(pattern):
        source[path.relative_to(root).as_posix()] = path.read_bytes()
source.update({name+"/"+key: data for key, data in player.items()})
out = root / "dist" / version
out.mkdir(parents=True, exist_ok=True)


def build(suffix, folder, contents):
    target = out / f"{name}-{version}{suffix}.zip"
    entries = {folder+"/"+key: contents[key] for key in sorted(contents)}
    with ZipFile(target, "w") as archive:
        for key, data in entries.items():
            archive.writestr(ZipInfo(key), data, compress_type=ZIP_DEFLATED)
    with ZipFile(target) as archive, TemporaryDirectory() as clean:
        if archive.namelist() != list(entries) or archive.testzip() is not None:
            raise ValueError("Invalid archive " + target.name)
        archive.extractall(clean)
        for key, data in entries.items():
            if (Path(clean) / key).read_bytes() != data:
                raise ValueError("Extraction mismatch " + key)
        if not suffix and archive.read("WhatsTheProfit/WhatsTheProfit.toc") != toc.read_bytes():
            raise ValueError("Incorrect runtime manifest")
    print(target, len(entries), "files verified")
    return sha256(target.read_bytes()).hexdigest() + "  " + target.name + "\n"


checksums = build("", name, player) + build("-source", name+"-"+version, source)
(out / "SHA256SUMS.txt").write_bytes(checksums.encode("ascii"))
