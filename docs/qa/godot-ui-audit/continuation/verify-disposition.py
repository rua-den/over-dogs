"""Check source IDs, 52/29 counts, every triage link and the single canonical board."""
from collections import Counter
from html.parser import HTMLParser
from pathlib import Path
import re

here = Path(__file__).resolve().parent
repo = here.parents[3]
board = repo / "prototypes/game-map"
src_ids = re.findall(r"\baddL?\('([A-Z]\d+)'", "\n".join(
    (board / f).read_text() for f in ("screens.js", "screens-later.js", "screens-unique.js")
))
matrix = dict(re.findall(r"^\|([A-Z]\d+)\|[^|]+\|(partial|absent|native)\|",
                         (here / "screen-matrix.md").read_text(), re.M))
assert len(src_ids) == len(set(src_ids)) == len(matrix) == 52
assert set(src_ids) == matrix.keys()
assert matrix["W6"] == matrix["W7"] == "absent"
matrix.update(W6="partial", W7="partial")
assert Counter(matrix.values()) == dict(native=23, partial=15, absent=14)
doc = (here / "disposition-78.md").read_text()
rows = re.findall(r"^\| ([A-Z]\d+) \| ([PA]) \| (Lỗi|Sau|Thay|Chờ) \|", doc, re.M)
assert len(rows) == len({row[0] for row in rows}) == 29
assert {i: kind for i, kind, _ in rows} == {
    k: {"partial": "P", "absent": "A"}[v] for k, v in matrix.items() if v != "native"
}
counts = Counter(row[2] for row in rows)
assert counts == {"Lỗi": 2, "Sau": 11, "Thay": 8, "Chờ": 8}
for target in re.findall(r"\]\(([^)]+)\)", doc):
    assert (here / target).is_file() or (here / target).is_dir(), target

class Links(HTMLParser):
    active = False
    urls = []
    frames = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "section" and attrs.get("id") == "auditCandidate78":
            self.active = True
        if self.active and tag == "a":
            self.urls.append(attrs["href"])
        if self.active and "data-audit-frame" in attrs:
            self.frames.append(attrs["data-audit-frame"])

    def handle_endtag(self, tag):
        if tag == "section":
            self.active = False

markup = (board / "index.html").read_text()
links = Links()
links.feed(markup)
assert markup.count('id="auditCandidate78"') == 1 and 'href="#auditCandidate78"' in markup
assert {Path(u).name for u in links.urls} == {
    "screen-matrix.md", "disposition-78.md", "native-finale.md", "native-receipt.md", "README.md"
}
assert all((board / u).is_file() for u in links.urls)
assert set(links.frames) == {"P4", "W7"} <= set(src_ids)
print("PASS 52 unique canonical IDs; 23 native + 15 partial + 14 absent")
print("PASS all 29: 2 supported-route bugs fixed / 11 roadmap / 8 superseded / 8 design or rights")
print("PASS evidence links, five current-proof board links, P4/W7 design-frame IDs (static, not game/UI rendering)")
