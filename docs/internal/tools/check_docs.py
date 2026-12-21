#!/usr/bin/env python3
import re
import sys
from pathlib import Path

DOCS_ROOT = Path(__file__).resolve().parents[1]   # docs/internal
REPO_ROOT = DOCS_ROOT.parents[1]                  # repo root
SKIP = {".git", ".obsidian", "node_modules", "result"}
errors = []

def rel(p: Path) -> str:
    return p.relative_to(REPO_ROOT).as_posix()

md_files = sorted(
    p for p in REPO_ROOT.rglob("*.md")
    if not any(part in SKIP for part in p.parts)
)
texts = {}
for p in md_files:
    text = p.read_text(encoding="utf-8")
    texts[p] = text
    is_docs = p.relative_to(REPO_ROOT).parts[0] == "docs"
    if not is_docs:
        continue
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        errors.append(f"{rel(p)}: sin front matter")
        continue
    parts = text.split("---", 2)
    fm = parts[1] if len(parts) > 1 else ""
    for key in ("status", "updated", "owner"):
        if not re.search(rf"^{key}:", fm, re.MULTILINE):
            errors.append(f"{rel(p)}: front matter sin '{key}'")

adr_dir = DOCS_ROOT / "02-decisions"
ids = {}
for p in sorted(adr_dir.glob("ADR-*.md")):
    t = p.read_text(encoding="utf-8")
    m = re.search(r"^id: (ADR-\d{4})$", t, re.MULTILINE)
    if not m:
        errors.append(f"{rel(p)}: sin id de ADR")
        continue
    aid = m.group(1)
    if aid in ids:
        errors.append(f"ID duplicado {aid}: {rel(ids[aid])} y {rel(p)}")
    ids[aid] = p

for p, t in texts.items():
    for ref in sorted(set(re.findall(r"ADR-\d{4}", t))):
        if ref not in ids:
            errors.append(f"{rel(p)}: referencia a {ref} inexistente")

link_re = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
for p, t in texts.items():
    for target in link_re.findall(t):
        target = target.strip()
        if target.startswith(("http://", "https://", "mailto:", "#")):
            continue
        path = target.split("#")[0]
        if not path:
            continue
        if not (p.parent / path).resolve().exists():
            errors.append(f"{rel(p)}: enlace roto -> {target}")

if errors:
    print(f"{len(errors)} error(es):")
    for e in errors:
        print(" -", e)
    sys.exit(1)
print(f"OK: {len(md_files)} documentos, {len(ids)} ADRs, sin errores.")
