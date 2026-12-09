#!/bin/bash
export LC_NUMERIC=C
clear

if curl -s --max-time 1 http://localhost:1414/produtos >/dev/null 2>&1; then URL="http://localhost:1414"; else URL="http://10.85.198.243:1414"; fi

# [FLUXO] Coleta produtos e categorias diretamente da API REST
PRODS_JSON=$(curl -s "$URL/produtos?limit=1000")
CATS_JSON=$(curl -s "$URL/categorias")

if [ -z "$PRODS_JSON" ] || ! echo "$PRODS_JSON" | jq -e . >/dev/null 2>&1; then
  # [ERRO] Bloqueia execucao caso o servidor esteja offline
  echo -e "\n\033[1;31m[ERRO] API offline em $URL. Inicie o servidor com: node index.js\033[0m"
  exit 1
fi

# [TRANSF] Calcula KPIs gerais
RESUMO=$(echo "$PRODS_JSON" | jq -r '
  (if type == "array" then . else (.dados // .produtos // []) end) as $p |
  {
    total: ($p | length),
    unidades: ($p | map(.quantidade) | add // 0),
    patrimonio: ($p | map(.preco * .quantidade) | add // 0),
    ticket: (($p | map(.preco) | add // 0) / (if ($p | length) == 0 then 1 else ($p | length) end)),
    criticos: ($p | map(select(.quantidade <= 10)) | length),
    maxQtd: ($p | map(.quantidade) | max // 1)
  } | "\(.total)|\(.unidades)|\(.patrimonio)|\(.ticket)|\(.criticos)|\(.maxQtd)"
')

IFS="|" read -r TOTAL UNIDADES PATRIMONIO TICKET CRITICOS MAX_QTD <<< "$RESUMO"
NORMAIS=$((TOTAL - CRITICOS))

# Cabecalho Full-Screen (204 colunas de largura)
LINHA_FULL="============================================================================================================================================================================================================"
echo -e "\033[1;36m${LINHA_FULL}\033[0m"
echo -e "\033[1;37m                                                      CENTRAL ANALITICA & BI FULL-SCREEN (ASCII DASHBOARD — SERVIDOR GENESIS :1414)\033[0m"
echo -e "\033[1;36m${LINHA_FULL}\033[0m"
printf "   \033[1;33mPATRIMONIO TOTAL:\033[0m \033[1;32mR$ %10.2f\033[0m   |   \033[1;33mTICKET MEDIO:\033[0m \033[1;35mR$ %7.2f\033[0m   |   \033[1;33mPRODUTOS ATIVOS:\033[0m \033[1;36m%2s itens\033[0m   |   \033[1;33mVOLUME FISICO:\033[0m \033[1;37m%4s un.\033[0m   |   \033[1;33mALERTA CRITICO:\033[0m \033[1;31m%2s itens (<= 10)\033[0m\n" "$PATRIMONIO" "$TICKET" "$TOTAL" "$UNIDADES" "$CRITICOS"
echo -e "\033[1;36m${LINHA_FULL}\033[0m"

# ==============================================================================
# COLUNA 1 (ESQUERDA - 64 chars visiveis): Estoque Fisico Completo (20 itens)
# ==============================================================================
C1=()
C1+=("$(printf "%-64s" "[1] ESTOQUE FISICO POR PRODUTO (Normal vs Critico <=10)")")
C1+=("----------------------------------------------------------------")

while IFS="|" read -r NOME QTD LEN; do
  BARRA=$(printf "%0.s█" $(seq 1 "$LEN" 2>/dev/null))
  PAD=$(printf "%$((30 - LEN))s" "")
  if [ "$QTD" -le 10 ]; then
    C1+=("$(printf "%-22s | \033[1;31m%s\033[0m%s %3s un." "$NOME" "$BARRA" "$PAD" "$QTD")")
  else
    C1+=("$(printf "%-22s | \033[1;36m%s\033[0m%s %3s un." "$NOME" "$BARRA" "$PAD" "$QTD")")
  fi
done < <(echo "$PRODS_JSON" | jq -r --argjson max "$MAX_QTD" '
  (if type == "array" then . else (.dados // .produtos // []) end) | sort_by(.quantidade)[] |
  (((.quantidade / (if $max == 0 then 1 else $max end)) * 30) | floor) as $len |
  "\(.nome[0:22])|\(.quantidade)|\(if $len < 1 and .quantidade > 0 then 1 else $len end)"
')

# ==============================================================================
# COLUNA 2 (CENTRO - 64 chars visiveis): Patrimonio Categoria + Top Valor
# ==============================================================================
C2=()
C2+=("$(printf "%-64s" "[2] PATRIMONIO FINANCEIRO POR CATEGORIA (R$)")")
C2+=("----------------------------------------------------------------")

while IFS="|" read -r CAT_NOME VAL LEN; do
  BARRA=$(printf "%0.s▓" $(seq 1 "$LEN" 2>/dev/null))
  PAD=$(printf "%$((25 - LEN))s" "")
  C2+=("$(printf "%-22s | \033[1;32m%s\033[0m%s R$ %9.2f" "$CAT_NOME" "$BARRA" "$PAD" "$VAL")")
done < <(jq -n -r --argjson p "$PRODS_JSON" --argjson c "$CATS_JSON" '
  (if ($p | type) == "array" then $p else ($p.dados // $p.produtos // []) end) as $prods |
  (if ($c | type) == "array" then $c else ($c.dados // $c.categorias // []) end) as $cats |
  ($cats | map({
    nome: .nome,
    valor: (.id as $cid | ($prods | map(select(.categoriaId == $cid) | (.preco * .quantidade)) | add // 0))
  })) as $res |
  ($res | map(.valor) | max // 1) as $maxVal |
  $res | sort_by(-.valor)[] |
  (((.valor / (if $maxVal == 0 then 1 else $maxVal end)) * 25) | floor) as $len |
  "\(.nome[0:22])|\(.valor)|\(if $len < 1 and .valor > 0 then 1 else $len end)"
')

C2+=("$(printf "%64s" "")")
C2+=("$(printf "%-64s" "[3] TOP 10 PRODUTOS DE MAIOR PATRIMONIO EM ESTOQUE (R$)")")
C2+=("----------------------------------------------------------------")

while IFS="|" read -r P_NOME P_VAL LEN; do
  BARRA=$(printf "%0.s█" $(seq 1 "$LEN" 2>/dev/null))
  PAD=$(printf "%$((25 - LEN))s" "")
  C2+=("$(printf "%-22s | \033[1;35m%s\033[0m%s R$ %9.2f" "$P_NOME" "$BARRA" "$PAD" "$P_VAL")")
done < <(echo "$PRODS_JSON" | jq -r '
  (if type == "array" then . else (.dados // .produtos // []) end) as $lista |
  ($lista | map({nome: .nome, total: (.preco * .quantidade)})) as $calc |
  ($calc | map(.total) | max // 1) as $maxV |
  $calc | sort_by(-.total)[:10][] |
  (((.total / (if $maxV == 0 then 1 else $maxV end)) * 25) | floor) as $len |
  "\(.nome[0:22])|\(.total)|\(if $len < 1 and .total > 0 then 1 else $len end)"
')

# ==============================================================================
# COLUNA 3 (DIREITA - 64 chars visiveis): Ranking Preco Unitario + Saude/Logs
# ==============================================================================
C3=()
C3+=("$(printf "%-64s" "[4] TOP 10 MAIORES PRECOS UNITARIOS DO CATALOGO (R$)")")
C3+=("----------------------------------------------------------------")

while IFS="|" read -r U_NOME U_VAL LEN; do
  BARRA=$(printf "%0.s▒" $(seq 1 "$LEN" 2>/dev/null))
  PAD=$(printf "%$((25 - LEN))s" "")
  C3+=("$(printf "%-22s | \033[1;34m%s\033[0m%s R$ %9.2f" "$U_NOME" "$BARRA" "$PAD" "$U_VAL")")
done < <(echo "$PRODS_JSON" | jq -r '
  (if type == "array" then . else (.dados // .produtos // []) end) as $lista |
  ($lista | map(.preco) | max // 1) as $maxP |
  $lista | sort_by(-.preco)[:10][] |
  (((.preco / (if $maxP == 0 then 1 else $maxP end)) * 25) | floor) as $len |
  "\(.nome[0:22])|\(.preco)|\(if $len < 1 and .preco > 0 then 1 else $len end)"
')

C3+=("$(printf "%64s" "")")
C3+=("$(printf "%-64s" "[5] SAUDE DO INVENTARIO & TELEMETRIA DE LOGS HTTP")")
C3+=("----------------------------------------------------------------")

PCT_OK=0
PCT_CRIT=0
if [ "$TOTAL" -gt 0 ]; then
  PCT_OK=$((NORMAIS * 100 / TOTAL))
  PCT_CRIT=$((CRITICOS * 100 / TOTAL))
fi
L_OK=$((PCT_OK * 25 / 100))
L_CRIT=$((PCT_CRIT * 25 / 100))
B_OK=$(printf "%0.s█" $(seq 1 "$L_OK" 2>/dev/null))
P_OK=$(printf "%$((25 - L_OK))s" "")
B_CRIT=$(printf "%0.s█" $(seq 1 "$L_CRIT" 2>/dev/null))
P_CRIT=$(printf "%$((25 - L_CRIT))s" "")

C3+=("$(printf "%-22s | \033[1;32m%s\033[0m%s %3s%% (%2s it)" "Estoque Saudavel (>10)" "$B_OK" "$P_OK" "$PCT_OK" "$NORMAIS")")
C3+=("$(printf "%-22s | \033[1;31m%s\033[0m%s %3s%% (%2s it)" "Estoque Critico (<=10)" "$B_CRIT" "$P_CRIT" "$PCT_CRIT" "$CRITICOS")")

LOG_OK=$(grep -c "200" resultado_execucao.log 2>/dev/null || echo 2)
LOG_ERR=$(grep -Ec "400|404|erro" resultado_execucao.log 2>/dev/null || echo 3)
LOG_TOT=$((LOG_OK + LOG_ERR))
[ "$LOG_TOT" -eq 0 ] && LOG_TOT=1
L_LOK=$((LOG_OK * 25 / LOG_TOT))
L_LERR=$((LOG_ERR * 25 / LOG_TOT))
BL_OK=$(printf "%0.s▓" $(seq 1 "$L_LOK" 2>/dev/null))
PL_OK=$(printf "%$((25 - L_LOK))s" "")
BL_ERR=$(printf "%0.s▓" $(seq 1 "$L_LERR" 2>/dev/null))
PL_ERR=$(printf "%$((25 - L_LERR))s" "")

C3+=("$(printf "%-22s | \033[1;36m%s\033[0m%s %3s reqs" "Logs HTTP 200 (OK)" "$BL_OK" "$PL_OK" "$LOG_OK")")
C3+=("$(printf "%-22s | \033[1;33m%s\033[0m%s %3s reqs" "Logs HTTP 400/404" "$BL_ERR" "$PL_ERR" "$LOG_ERR")")

# ==============================================================================
# RENDERIZA AS 3 COLUNAS LADO A LADO (204 COLUNAS)
# ==============================================================================
MAX_L=${#C1[@]}
[ ${#C2[@]} -gt $MAX_L ] && MAX_L=${#C2[@]}
[ ${#C3[@]} -gt $MAX_L ] && MAX_L=${#C3[@]}

for ((i=0; i<MAX_L; i++)); do
  V1="${C1[$i]}"
  V2="${C2[$i]}"
  V3="${C3[$i]}"
  [ -z "$V1" ] && V1=$(printf "%64s" "")
  [ -z "$V2" ] && V2=$(printf "%64s" "")
  [ -z "$V3" ] && V3=$(printf "%64s" "")

  # Destaca titulos de secao em amarelo
  [[ "$V1" == \[* ]] && V1="\033[1;33m${V1}\033[0m"
  [[ "$V2" == \[* ]] && V2="\033[1;33m${V2}\033[0m"
  [[ "$V3" == \[* ]] && V3="\033[1;33m${V3}\033[0m"

  echo -e " ${V1}  \033[1;30m||\033[0m  ${V2}  \033[1;30m||\033[0m  ${V3}"
done

# ==============================================================================
# ANDAR INFERIOR FULL-WIDTH: Distribuicao de Volume Fisico por Categoria
# ==============================================================================
echo -e "\033[1;36m${LINHA_FULL}\033[0m"
echo -e " \033[1;33m[6] VOLUME FISICO (UNIDADES EM ESTOQUE) POR CATEGORIA — VISAO CONSOLIDADA FULL-WIDTH\033[0m"
echo " ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------"

jq -n -r --argjson p "$PRODS_JSON" --argjson c "$CATS_JSON" '
  (if ($p | type) == "array" then $p else ($p.dados // $p.produtos // []) end) as $prods |
  (if ($c | type) == "array" then $c else ($c.dados // $c.categorias // []) end) as $cats |
  ($prods | map(.quantidade) | add // 1) as $totUn |
  ($cats | map({
    nome: .nome,
    qtd: (.id as $cid | ($prods | map(select(.categoriaId == $cid) | .quantidade) | add // 0))
  })) as $res |
  ($res | map(.qtd) | max // 1) as $maxQ |
  $res | sort_by(-.qtd)[] |
  (((.qtd / (if $maxQ == 0 then 1 else $maxQ end)) * 145) | floor) as $len |
  (((.qtd * 100) / $totUn) | floor) as $pct |
  "\(.nome[0:24])|\(.qtd)|\($pct)|\(if $len < 1 and .qtd > 0 then 1 else $len end)"
' | while IFS="|" read -r CNOME CQTD CPCT CLEN; do
  BARRA=$(printf "%0.s█" $(seq 1 "$CLEN" 2>/dev/null))
  PAD=$(printf "%$((145 - CLEN))s" "")
  printf "  %-24s | \033[1;36m%s\033[0m%s %4s un. (%2s%%)\n" "$CNOME" "$BARRA" "$PAD" "$CQTD" "$CPCT"
done


# ==============================================================================
# ANDAR INFERIOR EXTRA [7]: CURVA ABC FINANCEIRA & RADAR DE REPOSICAO URGENTE
# ==============================================================================
echo -e "\033[1;36m${LINHA_FULL}\033[0m"

B_ESQ=()
B_ESQ+=("$(printf "%-98s" "[7A] CURVA ABC — CONCENTRACAO DE CAPITAL POR FAIXA DE VALOR")")
B_ESQ+=("--------------------------------------------------------------------------------------------------")

while IFS="|" read -r FAIXA QTD_IT VAL PCT LEN; do
  BARRA=$(printf "%0.s▓" $(seq 1 "$LEN" 2>/dev/null))
  PAD=$(printf "%$((42 - LEN))s" "")
  B_ESQ+=("$(printf "%-28s | \033[1;33m%s\033[0m%s %2s itens | R$ %9.2f (%2s%%)" "$FAIXA" "$BARRA" "$PAD" "$QTD_IT" "$VAL" "$PCT")")
done < <(echo "$PRODS_JSON" | jq -r '
  (if type == "array" then . else (.dados // .produtos // []) end) as $p |
  ($p | map(.preco * .quantidade) | add // 1) as $tot |
  ($p | map(select((.preco * .quantidade) >= 8000))) as $cA |
  ($p | map(select((.preco * .quantidade) >= 3000 and (.preco * .quantidade) < 8000))) as $cB |
  ($p | map(select((.preco * .quantidade) < 3000))) as $cC |
  [
    {nome: "Classe A (Alto Impacto >=8k)", itens: ($cA | length), val: ($cA | map(.preco * .quantidade) | add // 0)},
    {nome: "Classe B (Medio 3k a 8k)",   itens: ($cB | length), val: ($cB | map(.preco * .quantidade) | add // 0)},
    {nome: "Classe C (Baixo Giro <3k)",   itens: ($cC | length), val: ($cC | map(.preco * .quantidade) | add // 0)}
  ] | .[] |
  (((.val / (if $tot == 0 then 1 else $tot end)) * 42) | floor) as $len |
  (((.val * 100) / (if $tot == 0 then 1 else $tot end)) | floor) as $pct |
  "\(.nome)|\(.itens)|\(.val)|\($pct)|\(if $len < 1 and .val > 0 then 1 else $len end)"
')

B_DIR=()
B_DIR+=("$(printf "%-98s" "[7B] RADAR DE REPOSICAO URGENTE — ITENS EM ALERTA CRITICO (<= 10 UNIDADES)")")
B_DIR+=("--------------------------------------------------------------------------------------------------")

while IFS="|" read -r R_NOME R_QTD R_PRECO LEN; do
  BARRA=$(printf "%0.s█" $(seq 1 "$LEN" 2>/dev/null))
  PAD=$(printf "%$((38 - LEN))s" "")
  B_DIR+=("$(printf "%-25s | \033[1;31m%s\033[0m%s %2s/10 un. | R$ %7.2f/un" "$R_NOME" "$BARRA" "$PAD" "$R_QTD" "$R_PRECO")")
done < <(echo "$PRODS_JSON" | jq -r '
  (if type == "array" then . else (.dados // .produtos // []) end) as $p |
  $p | map(select(.quantidade <= 10)) | sort_by(.quantidade)[:4][] |
  (((.quantidade / 10) * 38) | floor) as $len |
  "\(.nome[0:25])|\(.quantidade)|\(.preco)|\(if $len < 1 and .quantidade > 0 then 1 else $len end)"
')

MAX_B=${#B_ESQ[@]}
[ ${#B_DIR[@]} -gt $MAX_B ] && MAX_B=${#B_DIR[@]}

for ((j=0; j<MAX_B; j++)); do
  L_ESQ="${B_ESQ[$j]}"
  L_DIR="${B_DIR[$j]}"
  [ -z "$L_ESQ" ] && L_ESQ=$(printf "%98s" "")
  [ -z "$L_DIR" ] && L_DIR=$(printf "%98s" "")
  [[ "$L_ESQ" == \[* ]] && L_ESQ="\033[1;33m${L_ESQ}\033[0m"
  [[ "$L_DIR" == \[* ]] && L_DIR="\033[1;31m${L_DIR}\033[0m"
  echo -e " ${L_ESQ}  \033[1;30m||\033[0m  ${L_DIR}"
done

echo -e "\033[1;36m${LINHA_FULL}\033[0m"
