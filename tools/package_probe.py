"""Package only the local diagnostic addon. Never publish this test ZIP."""
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).absolute().parents[1]
folder = root / "diagnostics" / "WhatsTheProfit"
toc = folder / "WhatsTheProfit.toc"
scripts = [line for line in toc.read_text(encoding="utf-8").splitlines()
           if line and not line.startswith("#")]
if scripts != ["Probe.lua", "Core.lua"]:
    raise ValueError("Unexpected probe load order")
files = {f"WhatsTheProfit/{name}": (folder / name).read_bytes()
         for name in [toc.name, *scripts]}
target = root / "dist" / "WhatsTheProfit-diagnostics.zip"
target.parent.mkdir(exist_ok=True)
with ZipFile(target, "w", ZIP_DEFLATED) as archive:
    for name, data in files.items():
        archive.writestr(name, data)
with ZipFile(target) as archive:
    if archive.testzip() or archive.namelist() != list(files):
        raise ValueError("Invalid diagnostic ZIP")
    for name, data in files.items():
        if archive.read(name) != data:
            raise ValueError(name)
print(target)
