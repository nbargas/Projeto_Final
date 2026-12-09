#!/bin/bash
cd ~/Projeto_Final

# 1. Garante dependencias instaladas
[ ! -d "node_modules" ] && npm install

# 2. Reinicia a API em segundo plano para nao travar o terminal
pkill -f "node index.js" 2>/dev/null
nohup node index.js > servidor.log 2>&1 &
sleep 2

# 3. Detecta o ambiente e exibe os acessos prontos
echo "=================================================================="
if [ -n "$WEB_HOST" ]; then
  echo -e "\033[1;32m[ONLINE] Ambiente: Google Cloud Shell (Acesso Remoto)\033[0m"
  echo -e "Grafico Web : \033[1;36mhttps://1414-${WEB_HOST}/grafico\033[0m"
  echo -e "API JSON    : \033[1;36mhttps://1414-${WEB_HOST}/produtos\033[0m"
elif hostname -I 2>/dev/null | grep -q "10.85.198.243"; then
  echo -e "\033[1;32m[ONLINE] Ambiente: Servidor Genesis (Rede Local SENAI)\033[0m"
  echo -e "Grafico Web : \033[1;36mhttp://10.85.198.243:1414/grafico\033[0m"
  echo -e "API JSON    : \033[1;36mhttp://10.85.198.243:1414/produtos\033[0m"
else
  echo -e "\033[1;32m[ONLINE] Ambiente: Localhost\033[0m"
  echo -e "Grafico Web : \033[1;36mhttp://localhost:1414/grafico\033[0m"
fi
echo "=================================================================="
echo "Comandos rapidos:"
echo "  ./dashboard_widescreen.sh  -> Abre o BI Full-Screen no terminal"
echo "  ./test-api.sh              -> Abre o menu interativo completo"
echo "  ./exportar_dataset.sh      -> Gera o CSV para Data Science"
