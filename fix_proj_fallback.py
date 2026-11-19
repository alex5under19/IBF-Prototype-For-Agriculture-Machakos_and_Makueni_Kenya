"""Replace the hand-coded PROJ_DATA line in the IBF notebooks with a hand-coded-first block that
falls back to the active environment's PROJ database when the hand-coded one doesn't match it.
Run from the repo root:  python fix_proj_fallback.py"""
import glob, json

HAND = "/home/forecast/.local/lib/python3.10/site-packages/rasterio/proj_data"
OLD = f'os.environ["PROJ_DATA"] = "{HAND}"'

BLOCK = f'''# PROJ database: use the hand-coded path when it matches this environment's PROJ version,
# otherwise fall back to the environment's own database (sys.prefix/share/proj)
import sqlite3, sys
PROJ_HAND = "{HAND}"
PROJ_ENV = os.path.join(sys.prefix, "share", "proj")
def _proj_layout(d):
    db = os.path.join(d, "proj.db")
    if not os.path.exists(db):
        return None
    con = sqlite3.connect(f"file:{{db}}?mode=ro", uri=True)
    rows = dict(con.execute("SELECT key, value FROM metadata WHERE key LIKE 'DATABASE.LAYOUT.VERSION.%'"))
    con.close()
    return (int(rows.get("DATABASE.LAYOUT.VERSION.MAJOR", 0)), int(rows.get("DATABASE.LAYOUT.VERSION.MINOR", 0)))
_hand, _env = _proj_layout(PROJ_HAND), _proj_layout(PROJ_ENV)
os.environ["PROJ_DATA"] = PROJ_HAND if _hand is not None and (_env is None or _hand == _env) else PROJ_ENV
print("PROJ_DATA ->", os.environ["PROJ_DATA"], "| hand-coded layout:", _hand, "| env layout:", _env)'''

changed = []
for path in sorted(glob.glob("*/*.ipynb")):
    with open(path, encoding="utf-8") as f:
        nb = json.load(f)
    hit = False
    for cell in nb.get("cells", []):
        if cell.get("cell_type") != "code":
            continue
        src = "".join(cell["source"]) if isinstance(cell["source"], list) else cell["source"]
        if OLD in src:
            src = src.replace(OLD, BLOCK)
            cell["source"] = src.splitlines(keepends=True)
            hit = True
    if hit:
        with open(path, "w", encoding="utf-8") as f:
            json.dump(nb, f, indent=1, ensure_ascii=False)
            f.write("\n")
        changed.append(path)

print(f"Updated {len(changed)} notebook(s):")
for p in changed:
    print("  ", p)
