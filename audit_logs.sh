#!/usr/bin/env bash
# audit_logs.sh — [G4-N3-02] Auditoria de logs de debug.
# Varre lib/, test/, integration_test/. Saída: terminal + RELATORIO_LOGS.md.
# Exit 0 = limpo, 1 = pendência bloqueante (HIGH ou MED).

set -u
R="RELATORIO_LOGS.md"
G() { grep -rnE --include='*.dart' "$1" lib test integration_test 2>/dev/null || true; }
n() { [ -z "$1" ] && echo 0 || printf '%s\n' "$1" | wc -l | tr -d ' '; }

HIGH=$(G '(^|[^a-zA-Z0-9_.])print[[:space:]]*\(')
MED=$(G  '(^|[^a-zA-Z0-9_.])debugPrint[[:space:]]*\(')
LOW=$(G  '(^|[^a-zA-Z0-9_.])(developer|dev)\.log[[:space:]]*\(')
INFO=$(G "import[[:space:]]+['\"]dart:developer['\"]")
nH=$(n "$HIGH"); nM=$(n "$MED"); nL=$(n "$LOW"); nI=$(n "$INFO")
BLOCK=$((nH + nM)); TOTAL=$((BLOCK + nL + nI))

section() {
  local sev="$1" label="$2" count="$3" hits="$4" note="$5"
  printf '\n## %s [%s] — %d\nNota: %s\n' "$label" "$sev" "$count" "$note"
  [ "$count" -gt 0 ] && printf '\n```\n%s\n```\n' "$hits"
}

{
  echo "# Relatório de Auditoria de Logs — [G4-N3-02]"
  section HIGH "print()"               "$nH" "$HIGH" "Remover."
  section MED  "debugPrint()"          "$nM" "$MED"  "Suprimido em release, mas string fica no binário."
  section LOW  "developer.log()"       "$nL" "$LOW"  "Legítimo se atrás de wrapper kReleaseMode."
  section INFO "import dart:developer" "$nI" "$INFO" "Indica arquivos com módulo de logging."
  printf '\n---\n| ALTA | MÉDIA | BAIXA | INFO | Total |\n|---|---|---|---|---|\n| %d | %d | %d | %d | %d |\n' \
    "$nH" "$nM" "$nL" "$nI" "$TOTAL"
  [ "$BLOCK" -gt 0 ] && printf '\n**%d bloqueante(s)** — reportar ao grupo.\n' "$BLOCK"
} | tee "$R"

[ "$BLOCK" -gt 0 ] && exit 1 || exit 0
