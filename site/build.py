"""Writes index.html from template.html and packs/*.json, so the site always matches the packs."""
import html, json
from pathlib import Path
here = Path(__file__).resolve().parent
packs = sorted((json.loads(p.read_text()) | {"id": p.stem} for p in (here.parent / "packs").glob("*.json")), key=lambda p: p["order"])
BEST = {"featherlight": "inside", "truelight": "day", "amberfall": "sunset", "stillwater": "day", "mistwood": "sunset", "nightglass": "night", "silverscreen": "sunset", "stormfront": "day"}
GET = "https://github.com/Dalexen/featherlight-shaders/releases/latest/download/"
e = html.escape
cards = "\n".join(f'''<article id="{p['id']}">
<img src="img/{p['id']}-{BEST[p['id']]}.jpg" alt="A lakeside test scene lit by {e(p['name'])}" width="1600" height="900" loading="lazy">
<div class="cap"><div><h3>{e(p['name'])}</h3><p class="tag">{e(p['tagline'])}</p></div><a class="btn" href="{GET}{p['name']}.zip" aria-label="Download {e(p['name'])}">Download</a></div>
<p>{e(p['about'])}</p></article>''' for p in packs)
opts = lambda pick: "".join(f'<option value="{p["id"]}"{" selected" if p["id"] == pick else ""}>{e(p["name"])}</option>' for p in packs)
page = (here / "template.html").read_text()
for k, v in {"@CARDS@": cards, "@LEFT@": opts("stillwater"), "@RIGHT@": opts("stormfront"), "@COUNT@": str(len(packs))}.items():
    page = page.replace(k, v)
(here / "index.html").write_text(page)
print("site/index.html", len(packs), "packs")
