"""Build a local integration preview with the isolated diagnostic commands."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).absolute().parents[1]
runtime = root / "WhatsTheProfit"
probe = root / "diagnostics" / "WhatsTheProfit"
toc = (runtime / "WhatsTheProfit.toc").read_text(encoding="utf-8")
headers = [line for line in toc.splitlines() if line.startswith("##")]
files = [line.replace("\\", "/") for line in toc.splitlines() if line.endswith(".lua")]
if set(files) != {p.relative_to(runtime).as_posix() for p in runtime.rglob("*.lua")}:
    raise ValueError("Runtime TOC mismatch")
headers = [h for h in headers if not h.startswith(("## Title:", "## Notes:"))]
headers += ["## Title: WhatsTheProfit (WTP) - Integration Preview",
            "## Notes: Local testing only. Use /wtp help.",
            "## SavedVariables: WhatsTheProfitDiagnostics"]
entries = {name: (runtime / name).read_bytes() for name in files if name != "Commands.lua"}
entries["Probe.lua"] = (probe / "Probe.lua").read_bytes()
entries["Core.lua"] = (probe / "Core.lua").read_bytes()
entries["Preview.lua"] = (root / "diagnostics" / "Preview.lua").read_bytes()
manifest = headers + [""] + [name.replace("/", "\\") for name in entries]
entries["Logo.tga"] = (runtime / "Logo.tga").read_bytes()
entries["WhatsTheProfit.toc"] = ("\n".join(manifest) + "\n").encode()
target = root / "dist" / "WhatsTheProfit-preview.zip"
target.parent.mkdir(exist_ok=True)
with ZipFile(target, "w", ZIP_DEFLATED) as archive:
    for name, data in entries.items():
        archive.writestr("WhatsTheProfit/" + name, data)
with ZipFile(target) as archive:
    if archive.testzip() or len(archive.namelist()) != len(entries):
        raise ValueError("Invalid preview ZIP")
    for name, data in entries.items():
        if archive.read("WhatsTheProfit/" + name) != data:
            raise ValueError(name)
print(target)
