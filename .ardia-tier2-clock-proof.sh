#!/usr/bin/env bash
set -euo pipefail
export CARGO_PROFILE_TEST_DEBUG=0
store=crates/ardia-state/src/store.rs
log=$(mktemp)
trap 'git show "HEAD:$store" > "$store"; rm -f "$log"' EXIT
python3 - "$store" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
text = path.read_text()
start = text.index('    pub fn replace_settled(')
end = text.index('    pub fn replace(', start)
probes = text[start:end]
assert probes.count('let now = (self.clock)();') == 2
path.write_text(text[:start] + probes.replace('let now = (self.clock)();', 'let now = now_ms();') + text[end:])
PY
if cargo test --locked -p ardia-state --test store settled_replacements_keep_cleanup_on_the_store_clock >"$log" 2>&1; then
  tail -15 "$log"
  exit 1
fi
grep -F 'test settled_replacements_keep_cleanup_on_the_store_clock ... FAILED' "$log"
git show "HEAD:$store" > "$store"
cargo test --locked -p ardia-state --test store
