#!/usr/bin/env python3
"""Verify registered native files and static links/script bindings; not a browser or a visual test."""
import json, re, subprocess, sys
from pathlib import Path
from html.parser import HTMLParser

B = Path(__file__).resolve().parent
class Page(HTMLParser):
    def __init__(self):
        super().__init__(); self.ids=set(); self.links=[]; self.bindings=[]
    def handle_starttag(self, tag, props):
        props=dict(props)
        if "id" in props:
            assert props["id"] not in self.ids; self.ids.add(props["id"])
        for key in ("href","src"):
            if props.get(key): self.links.append(props[key])
        if props.get("data-photo"): self.bindings.append(props["data-photo"])
p=Page();p.feed((B/"index.html").read_text())
for attr in p.bindings: assert attr in p.ids, attr
for uri in p.links:
    if uri.startswith("https://github.com/rua-den/over-dogs/tree/"):
        continue  # explicitly labelled WIP links; no network/publication here
    path, _, anchor=uri.partition("#")
    if not path: assert anchor in p.ids, anchor
    else: assert (B/path).is_file(), path
js=(B/"audit.js").read_text()
for id in re.findall(r"\$\('([\w-]+)'\)",js): assert id in p.ids,id
subprocess.run([sys.executable,str(B/"make-audit.py"),"--check"],check=True)
data=json.loads((B/"audit-inventory.js").read_text().split("const NATIVE_AUDIT = ")[1].removesuffix(";\n"))
for dog in data["dogs"]:
    assert dog["portrait"] and (B/dog["portrait"]).is_file(),dog["id"]
    for layer in dog["layers"].values(): assert (B/layer).is_file(),layer
for item in data["items"]: assert item["icon"] and (B/item["icon"]).is_file(),item["id"]
print("PASS static audit index: registered links/anchor IDs, bindings, portraits, fitted PNGs and inventory icons. No screenshot claim.")
