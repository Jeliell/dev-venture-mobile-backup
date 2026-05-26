#!/usr/bin/env bash
# audit_dead_code.sh — [G4-N3-02] Verifica código morto e placeholders.
# Tipo 1: flutter analyze (warnings/unused). Tipo 2: placeholders do template.
# Saída: terminal + RELATORIO_DEAD_CODE.md. Exit 0 = limpo, 1 = pendência bloqueante.

set -u
R="RELATORIO_DEAD_CODE.md"
G() { grep -rnE --include='*.dart' "$1" lib test integration_test 2>/dev/null || true; }
n() { [ -z "$1" ] && echo 0 || printf '%s\n' "$1" | wc -l | tr -d ' '; }

# Tipo 1: flutter analyze (só warnings/infos relevantes; ignora erros de compilação)
if command -v flutter >/dev/null 2>&1; then
  ANALYZE=$(flutter analyze --no-fatal-infos 2>&1 | grep -E '(unused|dead|never)' || true)
  nA=$(n "$ANALYZE")
else
  ANALYZE=""
  nA=-1   # sentinel: -1 = não rodou, será exibido como SKIP
fi

# Tipo 2: placeholders do template flutter create
TPL_STR=$(G "['\"](Flutter Demo|Flutter Demo Home Page|You have pushed the button this many times|Increment|Your first Flutter app)['\"]")
TPL_CLS=$(G '\b(MyHomePage|_MyHomePageState|_incrementCounter|_counter)\b')
TPL_CMT=$(G '// (This widget is the root of your application|This trailing comma makes auto-formatting nicer|A few resources to get you started)')
THEME_DEMO=$(G "theme_demo|ThemeDemoPage")
TODOS=$(G '\b(TODO|FIXME|XXX|HACK)\b')

nS=$(n "$TPL_STR"); nC=$(n "$TPL_CLS"); nM=$(n "$TPL_CMT")
nT=$(n "$THEME_DEMO"); nD=$(n "$TODOS")

BLOCK_ANALYZE=0; [ "$nA" -gt 0 ] && BLOCK_ANALYZE=$nA
BLOCK=$((BLOCK_ANALYZE + nS + nC))   # bloqueantes: flutter analyze + strings + classes do template
TOTAL=$((BLOCK + nM + nT + nD))

section() {
  local sev="$1" label="$2" count="$3" hits="$4" note="$5"
  if [ "$count" -eq -1 ]; then
    printf '\n## %s [SKIP]\nNota: flutter não encontrado no PATH — rode `flutter analyze` manualmente.\n' "$label"
    return
  fi
  printf '\n## %s [%s] — %d\nNota: %s\n' "$label" "$sev" "$count" "$note"
  [ "$count" -gt 0 ] && printf '\n```\n%s\n```\n' "$hits"
}

{
  echo "# Relatório de Auditoria de Código Morto — [G4-N3-02]"
  section HIGH "flutter analyze (unused/dead/never)" "$nA" "$ANALYZE" "Itens detectados pelo analisador estático. Remover."
  section HIGH "Strings do template flutter create"  "$nS" "$TPL_STR" "Strings de placeholder. Substituir pelo conteúdo real."
  section HIGH "Classes/IDs do template"             "$nC" "$TPL_CLS" "MyHomePage/_counter etc. devem ser substituídos pelo widget real do app."
  section MED  "Comentários do template"             "$nM" "$TPL_CMT" "Comentários boilerplate do flutter create. Remover."
  section LOW  "Referências a theme_demo"            "$nT" "$THEME_DEMO" "Tela de demonstração de tema. Decidir com o grupo se vai pra produção."
  section LOW  "TODOs / FIXMEs"                      "$nD" "$TODOS"     "Marcadores pendentes. Resolver ou abrir issue."
  ANA_DISPLAY=$nA; [ "$nA" -eq -1 ] && ANA_DISPLAY="-"
  printf '\n---\n| analyze | str | cls | cmt | demo | TODO | Total |\n|---|---|---|---|---|---|---|\n| %s | %d | %d | %d | %d | %d | %d |\n' \
    "$ANA_DISPLAY" "$nS" "$nC" "$nM" "$nT" "$nD" "$TOTAL"
  [ "$BLOCK" -gt 0 ] && printf '\n**%d bloqueante(s)** — reportar ao grupo.\n' "$BLOCK"
} | tee "$R"

[ "$BLOCK" -gt 0 ] && exit 1 || exit 0
