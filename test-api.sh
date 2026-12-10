#!/bin/bash
URL="http://localhost:1414"

renderizar_graficos_terminal() {
  clear
  echo -e "\033[1;36m========================================================================\033[0m"
  echo -e "\033[1;37m       ANALYTICS & GRAFICOS NO TERMINAL (ASCII BI — GENESIS :1414)\033[0m"
  echo -e "\033[1;36m========================================================================\033[0m"

  # [FLUXO] Coleta produtos e categorias diretamente da API REST
  local PRODS_JSON=$(curl -s "$URL/produtos?limit=1000")
  local CATS_JSON=$(curl -s "$URL/categorias")

  if [ -z "$PRODS_JSON" ] || ! echo "$PRODS_JSON" | jq -e . >/dev/null 2>&1; then
    # [ERRO] Bloqueia execucao caso o servidor esteja offline
    echo -e "\n\033[1;31m[ERRO] API offline em $URL. Inicie o servidor com: node index.js\033[0m"
    pausar
    return
  fi

  # [TRANSF] Calcula KPIs gerais e valores maximos para escalonar as barras
  local RESUMO=$(echo "$PRODS_JSON" | jq -r '
    (.dados // .produtos // .) as $p |
    {
      total: ($p | length),
      unidades: ($p | map(.quantidade) | add // 0),
      patrimonio: ($p | map(.preco * .quantidade) | add // 0),
      criticos: ($p | map(select(.quantidade <= 10)) | length),
      maxQtd: ($p | map(.quantidade) | max // 1)
    } | "\(.total)|\(.unidades)|\(.patrimonio)|\(.criticos)|\(.maxQtd)"
  ')

  IFS="|" read -r TOTAL UNIDADES PATRIMONIO CRITICOS MAX_QTD <<< "$RESUMO"
  local NORMAIS=$((TOTAL - CRITICOS))

  echo -e "\n\033[1;33m[1] INDICADORES EXECUTIVOS (KPIs)\033[0m"
  printf "  Patrimonio Total : \033[1;32mR$ %.2f\033[0m   |   Produtos Ativos : \033[1;36m%s itens\033[0m\n" "$PATRIMONIO" "$TOTAL"
  printf "  Volume Fisico    : \033[1;37m%s unidades\033[0m   |   Alerta Critico  : \033[1;31m%s itens (<= 10)\033[0m\n" "$UNIDADES" "$CRITICOS"

  echo -e "\n\033[1;33m[2] NIVEL DE ESTOQUE POR PRODUTO (\033[1;36m■ Normal\033[0m  \033[1;31m■ Critico <= 10\033[0m)\033[0m"
  echo "  ----------------------------------------------------------------------"
  # [TRANSF] Gera barras proporcionais de ate 32 blocos para cada produto
  echo "$PRODS_JSON" | jq -r --argjson max "$MAX_QTD" '
    (.dados // .produtos // .) | sort_by(.quantidade)[] |
    (((.quantidade / (if $max == 0 then 1 else $max end)) * 32) | floor) as $len |
    "\(.nome[0:24])|\(.quantidade)|\(if $len < 1 and .quantidade > 0 then 1 else $len end)"
  ' | while IFS="|" read -r NOME QTD LEN; do
    BARRA=$(printf "%0.s█" $(seq 1 "$LEN" 2>/dev/null))
    if [ "$QTD" -le 10 ]; then
      printf "  %-24s | \033[1;31m%-32s\033[0m %3s un.\n" "$NOME" "$BARRA" "$QTD"
    else
      printf "  %-24s | \033[1;36m%-32s\033[0m %3s un.\n" "$NOME" "$BARRA" "$QTD"
    fi
  done

  echo -e "\n\033[1;33m[3] PATRIMONIO FINANCEIRO POR CATEGORIA (R$)\033[0m"
  echo "  ----------------------------------------------------------------------"
  # [TRANSF] Agrupa produtos por categoria e calcula barra proporcional ao valor financeiro
  jq -n --argjson p "$PRODS_JSON" --argjson c "$CATS_JSON" '
    ($p.dados // $p.produtos // $p) as $prods |
    ($c.dados // $c.categorias // $c) as $cats |
    ($cats | map({
      nome: .nome,
      valor: (.id as $cid | ($prods | map(select(.categoriaId == $cid) | (.preco * .quantidade)) | add // 0))
    })) as $res |
    ($res | map(.valor) | max // 1) as $maxVal |
    $res | sort_by(-.valor)[] |
    (((.valor / (if $maxVal == 0 then 1 else $maxVal end)) * 28) | floor) as $len |
    "\(.nome[0:24])|\(.valor)|\(if $len < 1 and .valor > 0 then 1 else $len end)"
  ' | while IFS="|" read -r CAT_NOME VAL LEN; do
    BARRA=$(printf "%0.s▓" $(seq 1 "$LEN" 2>/dev/null))
    printf "  %-24s | \033[1;32m%-28s\033[0m R$ %9.2f\n" "$CAT_NOME" "$BARRA" "$VAL"
  done

  echo -e "\n\033[1;33m[4] SAUDE DO INVENTARIO (SAUDAVEIS vs CRITICOS)\033[0m"
  echo "  ----------------------------------------------------------------------"
  local PCT_OK=0
  local PCT_CRIT=0
  if [ "$TOTAL" -gt 0 ]; then
    PCT_OK=$((NORMAIS * 100 / TOTAL))
    PCT_CRIT=$((CRITICOS * 100 / TOTAL))
  fi
  local B_OK=$(printf "%0.s█" $(seq 1 $((PCT_OK / 3)) 2>/dev/null))
  local B_CRIT=$(printf "%0.s█" $(seq 1 $((PCT_CRIT / 3)) 2>/dev/null))
  printf "  Saudaveis (> 10 un.)     | \033[1;32m%-33s\033[0m %3s%% (%s)\n" "$B_OK" "$PCT_OK" "$NORMAIS"
  printf "  Criticos  (<= 10 un.)    | \033[1;31m%-33s\033[0m %3s%% (%s)\n" "$B_CRIT" "$PCT_CRIT" "$CRITICOS"
  echo -e "\033[1;36m========================================================================\033[0m"
  pausar
}


# [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
pausar() { echo ""; read -p "Pressione [ENTER] para voltar..." _; }

submenu_categorias() {
  





while true; do
    clear
  echo -e "\033[1;36m╔════════════════════════════════════════════════════════════════════╗\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;37m[1] GESTAO DE CATEGORIAS (6 OPERACOES)\033[0m                            \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[1]\033[0m \033[1;37mListar todas as Categorias (com contagem)\033[0m                     \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[2]\033[0m \033[1;37mBuscar Categoria por Nome\033[0m                                     \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[3]\033[0m \033[1;37mDetalhar Categoria por ID (com seus produtos)\033[0m                 \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[4]\033[0m \033[1;37mCadastrar nova Categoria (POST)\033[0m                               \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[5]\033[0m \033[1;37mRenomear Categoria existente (PUT)\033[0m                            \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[6]\033[0m \033[1;37mExcluir Categoria vazia (DELETE)\033[0m                              \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;31m[0]\033[0m \033[0;37mVoltar ao Menu Principal\033[0m                                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m╚════════════════════════════════════════════════════════════════════╝\033[0m"
    # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
    read -p "Escolha uma opcao: " op; echo ""
    case "$op" in
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      1) curl -s "$URL/categorias" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      2) read -p "Termo de busca: " b; curl -s "$URL/categorias?busca=$b" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      3) read -p "ID da Categoria: " id; curl -s "$URL/categorias/$id" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      4) read -p "Nome da nova Categoria: " n; curl -s -X POST "$URL/categorias" -H "Content-Type: application/json" -d "{\"nome\":\"$n\"}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      5) read -p "ID da Categoria: " id; read -p "Novo nome: " n; curl -s -X PUT "$URL/categorias/$id" -H "Content-Type: application/json" -d "{\"nome\":\"$n\"}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      6) read -p "ID da Categoria para excluir: " id; curl -s -X DELETE "$URL/categorias/$id" | jq .; pausar ;;
      0) break ;;
      *) echo "Opcao invalida!"; sleep 1 ;;
    esac
  done
}

submenu_consultas_produtos() {
  while true; do
    clear
  echo -e "\033[1;36m╔════════════════════════════════════════════════════════════════════╗\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;37m[2] CONSULTAS E FILTROS DE PRODUTOS (8 OPCOES)\033[0m                    \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[1]\033[0m \033[1;37mListar todos os Produtos (GET)\033[0m                                \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[2]\033[0m \033[1;37mBuscar Produto especifico por ID (GET /:id)\033[0m                   \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[3]\033[0m \033[1;37mBuscar Produto por Nome (ex: Monitor, Teclado)\033[0m                \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[4]\033[0m \033[1;37mFiltrar Produtos por Categoria\033[0m                                \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[5]\033[0m \033[1;37mFiltrar Produtos por Faixa de Preco (Min/Max)\033[0m                 \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[6]\033[0m \033[1;37mOrdenar Produtos por Preco (Menor -> Maior)\033[0m                   \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[7]\033[0m \033[1;37mOrdenar Produtos por Preco (Maior -> Menor)\033[0m                   \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[8]\033[0m \033[1;37mListar Produtos Paginados (Pagina e Limite)\033[0m                   \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;31m[0]\033[0m \033[0;37mVoltar ao Menu Principal\033[0m                                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m╚════════════════════════════════════════════════════════════════════╝\033[0m"
    # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
    read -p "Escolha uma opcao: " op; echo ""
    case "$op" in
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      1) curl -s "$URL/produtos" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      2) read -p "ID do Produto: " id; curl -s "$URL/produtos/$id" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      3) read -p "Nome ou parte do nome: " b; curl -s "$URL/produtos?busca=$b" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      4) read -p "ID da Categoria (1 a 5): " c; curl -s "$URL/produtos?categoriaId=$c" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      5) read -p "Preco minimo: " min; read -p "Preco maximo: " max; curl -s "$URL/produtos?minPreco=$min&maxPreco=$max" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      6) curl -s "$URL/produtos?sort=preco_asc" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      7) curl -s "$URL/produtos?sort=preco_desc" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      8) read -p "Numero da Pagina (ex: 1): " p; read -p "Itens por pagina (ex: 5): " l; curl -s "$URL/produtos?page=$p&limit=$l" | jq .; pausar ;;
      0) break ;;
      *) echo "Opcao invalida!"; sleep 1 ;;
    esac
  done
}

submenu_crud_produtos() {
  while true; do
    clear
  echo -e "\033[1;36m╔════════════════════════════════════════════════════════════════════╗\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;37m[3] CADASTRO E EDICAO DE PRODUTOS (6 OPCOES)\033[0m                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[1]\033[0m \033[1;37mCadastrar novo Produto (POST)\033[0m                                 \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[2]\033[0m \033[1;37mAtualizar Produto completo (PUT)\033[0m                              \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[3]\033[0m \033[1;37mAtualizar apenas Preco do Produto (PATCH)\033[0m                     \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[4]\033[0m \033[1;37mAtualizar apenas Nome do Produto (PATCH)\033[0m                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[5]\033[0m \033[1;37mAtualizar apenas Categoria do Produto (PATCH)\033[0m                 \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[6]\033[0m \033[1;37mExcluir Produto definitivamente (DELETE)\033[0m                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;31m[0]\033[0m \033[0;37mVoltar ao Menu Principal\033[0m                                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m╚════════════════════════════════════════════════════════════════════╝\033[0m"
    # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
    read -p "Escolha uma opcao: " op; echo ""
    case "$op" in
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      1) read -p "Nome: " nome; read -p "Preco: " preco; read -p "Quantidade: " qtd; read -p "ID Categoria: " cat; curl -s -X POST "$URL/produtos" -H "Content-Type: application/json" -d "{\"nome\":\"$nome\",\"preco\":${preco//,/.},\"quantidade\":$qtd,\"categoriaId\":$cat}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      2) read -p "ID: " id; read -p "Novo Nome: " nome; read -p "Novo Preco: " preco; read -p "Nova Qtd: " qtd; read -p "Novo ID Cat: " cat; curl -s -X PUT "$URL/produtos/$id" -H "Content-Type: application/json" -d "{\"nome\":\"$nome\",\"preco\":${preco//,/.},\"quantidade\":$qtd,\"categoriaId\":$cat}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      3) read -p "ID: " id; read -p "Novo Preco: " preco; curl -s -X PATCH "$URL/produtos/$id" -H "Content-Type: application/json" -d "{\"preco\":${preco//,/.}}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      4) read -p "ID: " id; read -p "Novo Nome: " nome; curl -s -X PATCH "$URL/produtos/$id" -H "Content-Type: application/json" -d "{\"nome\":\"$nome\"}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      5) read -p "ID: " id; read -p "Novo ID Categoria: " cat; curl -s -X PATCH "$URL/produtos/$id" -H "Content-Type: application/json" -d "{\"categoriaId\":$cat}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      6) read -p "ID para deletar: " id; curl -s -X DELETE "$URL/produtos/$id" | jq .; pausar ;;
      0) break ;;
      *) echo "Opcao invalida!"; sleep 1 ;;
    esac
  done
}

submenu_estoque() {
  while true; do
    clear
  echo -e "\033[1;36m╔════════════════════════════════════════════════════════════════════╗\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;37m[4] MOVIMENTACAO DE ESTOQUE E PRECOS (5 OPCOES)\033[0m                   \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[1]\033[0m \033[1;37mRegistrar ENTRADA de mercadoria (+ Estoque)\033[0m                   \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[2]\033[0m \033[1;37mRegistrar SAIDA / Venda (- Estoque)\033[0m                           \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[3]\033[0m \033[1;37mVer Historico completo de Movimentacoes\033[0m                       \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[4]\033[0m \033[1;37mFiltrar Historico por Produto especifico\033[0m                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[5]\033[0m \033[1;37mAplicar Reajuste Percentual de Precos em Lote\033[0m                 \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;31m[0]\033[0m \033[0;37mVoltar ao Menu Principal\033[0m                                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m╚════════════════════════════════════════════════════════════════════╝\033[0m"
    # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
    read -p "Escolha uma opcao: " op; echo ""
    case "$op" in
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      1) read -p "ID do Produto: " id; read -p "Qtd entrada: " qtd; read -p "Observacao: " obs; curl -s -X POST "$URL/produtos/$id/movimentacao" -H "Content-Type: application/json" -d "{\"tipo\":\"ENTRADA\",\"quantidade\":$qtd,\"observacao\":\"$obs\"}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      2) read -p "ID do Produto: " id; read -p "Qtd saida: " qtd; read -p "Observacao: " obs; curl -s -X POST "$URL/produtos/$id/movimentacao" -H "Content-Type: application/json" -d "{\"tipo\":\"SAIDA\",\"quantidade\":$qtd,\"observacao\":\"$obs\"}" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      3) curl -s "$URL/produtos/estoque/movimentacoes" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      4) read -p "ID do Produto: " id; curl -s "$URL/produtos/estoque/movimentacoes?produtoId=$id" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      5) read -p "ID Categoria (Enter para TODAS): " cat; read -p "Percentual (ex: 10 ou -15): " perc; [ -z "$cat" ] && BODY="{\"percentual\":${perc//,/.}}" || BODY="{\"categoriaId\":$cat,\"percentual\":${perc//,/.}}"; curl -s -X POST "$URL/produtos/reajuste-precos" -H "Content-Type: application/json" -d "$BODY" | jq .; pausar ;;
      0) break ;;
      *) echo "Opcao invalida!"; sleep 1 ;;
    esac
  done
}

submenu_relatorios() {
  while true; do
    clear
  echo -e "\033[1;36m╔════════════════════════════════════════════════════════════════════╗\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;37m[5] RELATORIOS GERENCIAIS E AUDITORIA (4 OPCOES)\033[0m                  \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[1]\033[0m \033[1;37mDashboard Executivo (Patrimonio, Totais e Resumo)\033[0m             \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[2]\033[0m \033[1;37mAlerta de Estoque Critico (<= 10 unidades)\033[0m                    \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[3]\033[0m \033[1;37mRanking de Produtos com Menor Estoque\033[0m                         \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[4]\033[0m \033[1;37mHealth Check da API (Status e Uptime)\033[0m                         \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;31m[0]\033[0m \033[0;37mVoltar ao Menu Principal\033[0m                                      \033[1;36m║\033[0m"
  echo -e "\033[1;36m╚════════════════════════════════════════════════════════════════════╝\033[0m"
    # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
    read -p "Escolha uma opcao: " op; echo ""
    case "$op" in
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      1) curl -s "$URL/produtos/relatorio/geral" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      2) curl -s "$URL/produtos?estoqueCritico=true" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      3) curl -s "$URL/produtos?sort=qtd_asc" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      4) curl -s "$URL/health" | jq .; pausar ;;
      0) break ;;
      *) echo "Opcao invalida!"; sleep 1 ;;
    esac
  done
}

submenu_seguranca() {
  while true; do
    clear
    echo "===================================================="
    # [ERRO] Simulacao ou verificacao de falha HTTP e blindagem
    echo "   [6] TESTES DE BLINDAGEM E ERROS HTTP (6 OPCOES)  "
    echo "===================================================="
    # [ERRO] Simulacao ou verificacao de falha HTTP e blindagem
    echo "  [1] Erro 400 - Bloquear exclusao de categoria em uso"
    # [ERRO] Simulacao ou verificacao de falha HTTP e blindagem
    echo "  [2] Erro 400 - Bloquear saida maior que estoque atual"
    # [ERRO] Simulacao ou verificacao de falha HTTP e blindagem
    echo "  [3] Erro 400 - Bloquear caracteres especiais / SQLi"
    # [ERRO] Simulacao ou verificacao de falha HTTP e blindagem
    echo "  [4] Erro 415 - Enviar requisicao sem Content-Type JSON"
    # [ERRO] Simulacao ou verificacao de falha HTTP e blindagem
    echo "  [5] Erro 404 - Acessar rota inexistente na API"
    echo "  [6] SISTEMA  - Restaurar banco de dados original"
    echo "  [0] Voltar ao Menu Principal"
    echo "===================================================="
    # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
    read -p "Escolha uma opcao: " op; echo ""
    case "$op" in
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      1) curl -s -X DELETE "$URL/categorias/1" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      2) curl -s -X POST "$URL/produtos/6/movimentacao" -H "Content-Type: application/json" -d '{"tipo":"SAIDA","quantidade":9999}' | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      3) curl -s -X POST "$URL/produtos" -H "Content-Type: application/json" -d '{"nome":"<script>alert(1)</script>","preco":10,"quantidade":1,"categoriaId":1}' | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      4) curl -s -X POST "$URL/categorias" -d "nome=TesteSemJson" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      5) curl -s "$URL/rota-fantasma-teste" | jq .; pausar ;;
      # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
      6) curl -s -X POST "$URL/produtos/sistema/reset" -H "Content-Type: application/json" -d '{}' | jq .; pausar ;;
      0) break ;;
      *) echo "Opcao invalida!"; sleep 1 ;;
    esac
  done
}

while true; do
  clear
  KPI_RAW="\033[1;31m● API OFFLINE (Inicie com ./iniciar.sh)\033[0m"
  KPI_LEN=39
  if curl -s --max-time 1 "$URL/produtos?limit=1000" >/tmp/menu_prods.json 2>/dev/null && jq -e . /tmp/menu_prods.json >/dev/null 2>&1; then
    M_TOT=$(jq -r "(if type == \"array\" then . else (.dados // .produtos // []) end) | length" /tmp/menu_prods.json)
    M_PAT=$(jq -r "(if type == \"array\" then . else (.dados // .produtos // []) end) | map(.preco * .quantidade) | add // 0" /tmp/menu_prods.json)
    M_CRIT=$(jq -r "(if type == \"array\" then . else (.dados // .produtos // []) end) | map(select(.quantidade <= 10)) | length" /tmp/menu_prods.json)
    M_PAT_FMT=$(LC_NUMERIC=C printf "%.2f" "$M_PAT")
    KPI_TXT="● ONLINE  |  Itens: ${M_TOT}  |  Patrimonio: R$ ${M_PAT_FMT}  |  Criticos: ${M_CRIT}"
    KPI_LEN=${#KPI_TXT}
    KPI_RAW="\033[1;32m● ONLINE\033[0m  |  \033[1;37mItens:\033[0m \033[1;36m${M_TOT}\033[0m  |  \033[1;37mPatrimonio:\033[0m \033[1;32mR$ ${M_PAT_FMT}\033[0m  |  \033[1;37mCriticos:\033[0m \033[1;31m${M_CRIT}\033[0m"
  fi
  KPI_PAD=$(printf "%$((68 - KPI_LEN))s" "")

  echo -e "\033[1;36m╔══════════════════════════════════════════════════════════════════════╗\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;37mCENTRAL DE CONTROLE DA API — PROJETO FINAL (SENAI :1414)\033[0m           \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[0;37m35 Operacoes Integradas • Arquitetura MVC • Observabilidade BI\033[0m      \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠══════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m  ${KPI_RAW}${KPI_PAD}\033[1;36m║\033[0m"
  echo -e "\033[1;36m╠══════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[1]\033[0m \033[1;37mGestao de Categorias\033[0m             \033[0;36m(6 opcoes • CRUD)\033[0m              \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[2]\033[0m \033[1;37mConsultas e Filtros de Produtos\033[0m  \033[0;36m(8 opcoes • Busca & Pag.)\033[0m      \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[3]\033[0m \033[1;37mCadastro e Edicao de Produtos\033[0m    \033[0;36m(6 opcoes • Validacao)\033[0m         \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[4]\033[0m \033[1;37mMovimentacao de Estoque e Preco\033[0m  \033[0;36m(5 opcoes • Reajustes)\033[0m         \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[5]\033[0m \033[1;37mRelatorios e Dashboard\033[0m           \033[0;36m(4 opcoes • Auditoria)\033[0m         \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;33m[6]\033[0m \033[1;37mTestes de Seguranca e Sistema\033[0m    \033[0;36m(6 opcoes • Stress & Erros)\033[0m    \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠──────────────────────────────────────────────────────────────────────╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;32m[7]\033[0m \033[1;32mGrafico Interativo Web\033[0m           \033[1;30m(Dashboard Navegador)\033[0m          \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;35m[8]\033[0m \033[1;35mGraficos Full-Screen no Terminal\033[0m \033[1;30m(ASCII BI • 7 Paineis)\033[0m         \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠──────────────────────────────────────────────────────────────────────╣\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;31m[0]\033[0m \033[0;37mSair do Sistema\033[0m                                                  \033[1;36m║\033[0m"
  echo -e "\033[1;36m╚══════════════════════════════════════════════════════════════════════╝\033[0m"
  # [FLUXO] Envio de requisicao HTTP ou leitura de entrada do usuario
  read -p "Selecione o modulo desejado: " modulo
  case "$modulo" in
    1) submenu_categorias ;;
    2) submenu_consultas_produtos ;;
    3) submenu_crud_produtos ;;
    4) submenu_estoque ;;
    5) submenu_relatorios ;;
    6) submenu_seguranca ;;
    7)
      clear
  echo -e "\033[1;36m╔════════════════════════════════════════════════════════════════════╗\033[0m"
  echo -e "\033[1;36m║\033[0m  \033[1;37mDASHBOARD EXECUTIVO & GRAFICOS DE ESTOQUE\033[0m                         \033[1;36m║\033[0m"
  echo -e "\033[1;36m╠════════════════════════════════════════════════════════════════════╣\033[0m"
  echo -e "\033[1;36m║\033[0m                                                                    \033[1;36m║\033[0m"
      # [FLUXO] Verifica se o servidor Genesis esta online e exibe a URL da View
      if curl -s "$URL/health" >/dev/null 2>&1; then
  echo -e "\033[1;36m║\033[0m  Status do Servidor : \033[1;32mONLINE (Genesis :1414)\033[0m      \033[1;36m║\033[0m"
      else
  echo -e "\033[1;36m║\033[0m  Status do Servidor : \033[1;33mOFFLINE (Inicie com: node index.js)\033[0m\033[1;36m║\033[0m"
      fi
  echo -e "\033[1;36m║\033[0m                                                                    \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  Acesse no navegador: \033[1;36mhttp://10.85.198.243:1414/grafico\033[0m\033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m                                                                    \033[1;36m║\033[0m"
  echo -e "\033[1;36m║\033[0m  Dica: Segure CTRL e clique no link acima para abrir direto!       \033[1;36m║\033[0m"
  echo -e "\033[1;36m╚════════════════════════════════════════════════════════════════════╝\033[0m"
      pausar
      ;;
    8) ./dashboard_widescreen.sh; pausar ;;
    0) echo "Encerrando central de testes..."; break ;;
    # [ERRO] Simulacao ou verificacao de falha HTTP e blindagem
    *) echo "Modulo invalido!"; sleep 1 ;;
  esac
done
