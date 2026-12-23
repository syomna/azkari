#!/usr/bin/env bash
# Read-only audit of the rules in AGENTS.md. grep/find/wc/git only.
# Prints violations as "rule | file:line", nothing for rules that pass,
# then one "Rn: count" line per rule at the end.
set -u
cd "$(dirname "$0")/.." || exit 1

emit() { [ -n "${2:-}" ] && printf '%s\n' "$2" | sed "s/^/$1 | /"; return 0; }
cnt()  { printf '%s' "$1" | grep -c ''; }
# stdin: grep -nH output -> "file:line"
lines() { sed -E 's/^([^:]+):([0-9]+):.*$/\1:\2/'; }

# R1: lib/**/domain/** must not import package:flutter/ , /data/ , /presentation/
v1=$(find lib -path '*/domain/*' -name '*.dart' -exec grep -nH -E "^import .*(package:flutter/|/data/|/presentation/)" {} + 2>/dev/null | lines)
emit R1 "$v1"; c1=$(cnt "$v1")

# R2: no relative imports in lib/ (must be package:azkar_app/...)
v2=$(grep -rn --include='*.dart' -E "^import ['\"]\.\.?/" lib 2>/dev/null | lines)
emit R2 "$v2"; c2=$(cnt "$v2")

# R3: no .dart file in lib/ over 300 lines (number after ":" is the line count)
v3=$(find lib -name '*.dart' -exec wc -l {} + 2>/dev/null | awk '$2!="total" && $1>300 {print $2":"$1}')
emit R3 "$v3"; c3=$(cnt "$v3")

# R4: bare ScreenUtil.init outside core/utils/screen_util_config.dart (code lines only)
v4=$(grep -rn --include='*.dart' 'ScreenUtil\.init' lib test integration_test 2>/dev/null \
  | grep -v 'core/utils/screen_util_config.dart' \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//' | lines)
emit R4 "$v4"; c4=$(cnt "$v4")

# R5: print( calls in lib/ (code lines only; debugPrint has a capital P)
v5=$(grep -rn --include='*.dart' -E '(^|[^A-Za-z_])print\(' lib 2>/dev/null \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//' | lines)
emit R5 "$v5"; c5=$(cnt "$v5")

# R6: codegen traces: *.g.dart files, part '*.g.dart', json_serializable/json_annotation
v6=$({ find lib -name '*.g.dart' 2>/dev/null | sed 's/$/:0/'
       grep -rn --include='*.dart' -E "part '.*\.g\.dart'" lib 2>/dev/null | lines
       grep -rn --include='*.dart' -E 'json_serializable|json_annotation' lib 2>/dev/null | lines
       grep -nE 'json_serializable|json_annotation' pubspec.yaml 2>/dev/null | sed -E 's/^([0-9]+):.*$/pubspec.yaml:\1/'; } | sort -u)
emit R6 "$v6"; c6=$(cnt "$v6")

# R7: repo impls / usecases not referenced in di/injection_container.dart (no line -> :0)
v7=$(for f in $(find lib/features \( -path '*/data/repositories/*_impl.dart' -o -path '*/domain/usecases/*.dart' \) -print 2>/dev/null); do
  rel=${f#lib/}
  grep -qF "$rel" lib/di/injection_container.dart 2>/dev/null || echo "$f:0"
done)
emit R7 "$v7"; c7=$(cnt "$v7")

# R8: data/repositories files that never mention Either<Failure (no line -> :0)
v8=$(for f in $(find lib/features -path '*/data/repositories/*.dart' -print 2>/dev/null); do
  grep -q 'Either<Failure' "$f" || echo "$f:0"
done)
emit R8 "$v8"; c8=$(cnt "$v8")

# R9: presentation files importing /data/ directly
v9=$(find lib/features -path '*/presentation/*' -name '*.dart' -exec grep -nH -E "^import .*/data/" {} + 2>/dev/null | lines)
emit R9 "$v9"; c9=$(cnt "$v9")

# R10: features without a matching test/features/<name>/ folder (no line -> :0)
v10=$(for d in lib/features/*/; do
  n=$(basename "$d")
  [ -d "test/features/$n" ] || echo "lib/features/$n:0"
done)
emit R10 "$v10"; c10=$(cnt "$v10")

echo "R1: $c1"
echo "R2: $c2"
echo "R3: $c3"
echo "R4: $c4"
echo "R5: $c5"
echo "R6: $c6"
echo "R7: $c7"
echo "R8: $c8"
echo "R9: $c9"
echo "R10: $c10"
