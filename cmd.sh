#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
if [ ! -d ".venv" ]; then
    python3 -m venv .venv
fi
source .venv/bin/activate
python -m pip install --quiet -r packages/main.txt
jinja2 docs/metadata/CITATION.cff.j2 docs/metadata/main.yaml \
    --format=yaml \
    --strict \
    --trim-blocks \
    -o CITATION.cff
cffconvert --infile CITATION.cff --validate
BIBTEX=$(python - <<'PY'
import re
from pathlib import Path
from unicodedata import normalize
from cffconvert import Citation
from yaml import safe_load
def normalize_key_text(value):
    ascii_value = normalize("NFKD", value).encode("ascii", "ignore").decode("ascii")
    return ascii_value.lower()
metadata = safe_load(Path("docs/metadata/main.yaml").read_text(encoding="utf-8"))
surname = normalize_key_text(metadata["authors"][0]["family_names"])
key = re.sub(r"[^a-z0-9]", "", surname) or "thesis"
year = metadata.get("year")
if year is not None:
    key += re.sub(r"[^0-9]", "", str(year))
title_word = re.search(r"[a-z0-9]+", normalize_key_text(metadata["title"]))
if title_word:
    key += title_word.group()
citation = Citation(Path("CITATION.cff").read_text(encoding="utf-8"))
header, *fields, footer = citation.as_bibtex(reference=key).splitlines()
print(header, *(f"    {field}" for field in fields), footer, sep="\n")
PY
)
jinja2 docs/metadata/README.md.j2 docs/metadata/main.yaml \
    --format=yaml \
    --strict \
    --trim-blocks \
    -D "bibtex=${BIBTEX}" \
    -o README.md
deactivate

# -------------------------