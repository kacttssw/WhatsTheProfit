"""Optional runner for machines with Lupa and no standalone Lua executable."""
import sys
from pathlib import Path

root = Path(__file__).absolute().parents[1]
if Path.cwd() != root:
    raise SystemExit("Run python tools/test.py from the repository root.")
sys.path.insert(0, str(root / ".local-test"))
from lupa import lua51, luajit21

for engine in (lua51, luajit21):
    print(engine.__name__, flush=True)
    engine.LuaRuntime().execute("dofile('tests/run.lua')")
    if "--bench" in sys.argv:
        engine.LuaRuntime().execute("dofile('tests/bench.lua')")
