"""Build a local window test ZIP. This is not a release builder."""
from pathlib import Path
from xml.etree import ElementTree
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).absolute().parents[1]
runtime = root / "WhatsTheProfit"
toc = runtime / "WhatsTheProfit.toc"
lines = toc.read_text(encoding="utf-8").splitlines()
scripts = [line.strip().replace("\\", "/") for line in lines
           if line.strip() and not line.startswith("#")]
actual = {file.relative_to(runtime).as_posix() for file in runtime.rglob("*.lua")}
if len(scripts) != len(actual) or set(scripts) != actual:
    raise ValueError("TOC does not list every runtime file exactly once")
if {"Probe.lua", "Preview.lua"} & actual or scripts[-1] != "Runtime.lua":
    raise ValueError("Unexpected runtime load order or diagnostic files")
binding = ElementTree.parse(runtime / "Bindings.xml").find("Binding")
if binding is None or binding.get("name") != "WHATSTHEPROFIT_TOGGLE":
    raise ValueError("Missing toggle binding")

files = {"WhatsTheProfit/" + name: (runtime / name).read_bytes()
           for name in [toc.name, "Bindings.xml", "Logo.tga", *scripts]}
target = root / "dist" / "WhatsTheProfit-ui-test.zip"
target.parent.mkdir(exist_ok=True)
with ZipFile(target, "w", ZIP_DEFLATED) as archive:
    for name, data in files.items():
        archive.writestr(name, data)
with ZipFile(target) as archive:
    if archive.testzip() or archive.namelist() != list(files):
        raise ValueError("Invalid UI test ZIP")
    for name, data in files.items():
        if archive.read(name) != data:
            raise ValueError(name)
print(target, len(files), "files verified")
