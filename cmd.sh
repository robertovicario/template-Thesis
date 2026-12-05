#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
if [ ! -d ".venv" ]; then
    python3 -m venv .venv
fi
source .venv/bin/activate
python -m pip --cache-dir "$VIRTUAL_ENV/pip-cache" install --quiet -r packages/main.txt
jinja2 docs/metadata/CITATION.cff.j2 docs/metadata/main.yaml \
    --format=yaml \
    --strict \
    --trim-blocks \
    -o CITATION.cff
cffconvert --infile CITATION.cff --validate
BIBTEX=$(
    export GEM_HOME="$VIRTUAL_ENV/gems"
    export GEM_PATH="$GEM_HOME"
    export GEM_SPEC_CACHE="$VIRTUAL_ENV/gem-spec-cache"
    if ! gem list --installed --exact cff --version 1.3.0 >/dev/null; then
        gem install cff --version 1.3.0 --no-document >&2
    fi
    ruby scripts/cff.rb CITATION.cff
)
jinja2 docs/metadata/README.md.j2 docs/metadata/main.yaml \
    --format=yaml \
    --strict \
    --trim-blocks \
    -D "bibtex=${BIBTEX}" \
    -o README.md
deactivate

# -------------------------