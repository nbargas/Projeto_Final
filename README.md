# 📦 API RESTful de Gestão de Estoque, BI & Observabilidade

> **Projeto Final — SENAI**
> Ecossistema completo de gerenciamento de inventário, integrando back-end **MVC** em Node.js, **Central de Comando TUI** no terminal, **Dashboards de Business Intelligence** (Web & ASCII Full-Screen) e pipeline **ETL** para Ciência de Dados.

<br>

---
## 🎯 1. Visão Geral e Diferenciais
---

O sistema resolve o controle operacional e analítico de estoques de hardware e periféricos, unindo engenharia de back-end com automação de linha de comando e visualização executiva de dados:

<hr>

* 💾 **Persistência Portátil (`database.json`):** Armazenamento local estruturado com leitura e escrita segura, rodando imediatamente em servidores Linux, containers ou nuvem sem exigir bancos externos.

<hr>

* 🛡️ **Integridade Referencial e Validações:** Bloqueio automático de cadastros inválidos, preços/quantidades negativas e exclusão de categorias com produtos vinculados.

<hr>

* 🖥️ **Central de Comando TUI (`test-api.sh`):** Interface textual estilizada com caixas Unicode, cores ANSI e telemetria ao vivo no cabeçalho para operar 35 rotinas diretamente pelo terminal.

<hr>

* 📊 **Business Intelligence Duplo:** Painel Web interativo (`/grafico`) sincronizado com um Dashboard ASCII Full-Screen (`dashboard_widescreen.sh`) de **7 gráficos simultâneos**.

<hr>

* ⚙️ **Pipeline ETL & Observabilidade:** Extração e transformação automatizada para CSV (`dataset_analitico.csv`) e rastreamento semântico de logs (`[FLUXO]`, `[TRANSF]`, `[ERRO]`).

<br>

---
## 🏗️ 2. Arquitetura MVC e Estrutura do Repositório
---

O código segue a separação de responsabilidades do padrão **Model-View-Controller**, isolando regras de negócio, persistência e interfaces:

<br>

```text
Projeto_Final/
│
├── index.js                    # Ponto de entrada da aplicação e servidor Express (porta 1414)
├── package.json                # Dependências (express, cors) e metadados do projeto
├── database.json               # Persistência local estruturada (categorias e produtos)
│
├── src/
│   ├── controllers/            # Regras de negócio, validações e tratamento de status HTTP
│   │   ├── categoriaController.js
│   │   └── produtoController.js
│   │
│   ├── models/                 # Camada de acesso, geração de IDs e escrita no database.json
│   │   ├── categoriaModel.js
│   │   └── produtoModel.js
│   │
│   ├── routes/                 # Definição das rotas RESTful e entrega da interface Web
│   │   ├── categoriaRoutes.js
│   │   └── produtoRoutes.js
│   │
│   └── views/
│       └── grafico.html        # Dashboard Web responsivo com KPIs e gráficos dinâmicos
│
├── iniciar.sh                  # Inicializador universal (autodetecta Genesis, Cloud Shell ou Local)
├── test-api.sh                 # Central de Comando CLI TUI (35 operações em 6 módulos + BI)
├── dashboard_widescreen.sh     # Painel analítico ASCII Full-Screen (7 gráficos simultâneos)
├── exportar_dataset.sh         # Pipeline ETL em Bash + jq para geração de base CSV
│
├── dataset_analitico.csv       # Dataset tabular exportado para análise estatística
├── resultado_execucao.log      # Log técnico para auditoria de requisições HTTP
└── README.md                   # Documentação oficial do repositório
```

<br>

---
## 🧬 3. Modelagem de Dados e Regras de Negócio
---

<hr>

### 🗂️ Coleção `categorias`
<hr>

```json
{
  "id": 1,
  "nome": "Hardware e Componentes"
}
```

<br>

<hr>

### 📦 Coleção `produtos`
<hr>

```json
{
  "id": 1,
  "nome": "Placa de Video RTX 4060",
  "preco": 2418.90,
  "quantidade": 6,
  "categoriaId": 1
}
```

<br>

<hr>

### 📌 Regras de Negócio Aplicadas
<hr>

1. **Campos Obrigatórios:** Rejeita qualquer produto sem `nome`, `preco` numérico positivo (`> 0`), `quantidade` inteira (`>= 0`) ou `categoriaId` válido.
2. **Integridade Referencial:**
   * Valida se o `categoriaId` existe antes de criar ou editar um produto (`404 Not Found` se inexistente).
   * Impede a exclusão (`DELETE /categorias/:id`) de qualquer categoria que possua produtos associados (`400 Bad Request`).
3. **Alerta de Estoque Crítico:** Itens com `quantidade <= 10` unidades são marcados automaticamente como **CRÍTICOS** nos relatórios, na telemetria do terminal e nos gráficos.

<br>

---
## 🔌 4. Endpoints da API RESTful
---

A API opera na porta **`1414`** (`http://10.85.198.243:1414`) com respostas padronizadas em `application/json`.

<br>

<hr>

### 🏷️ Rotas de Categorias (`/categorias`)
<hr>

* `GET /categorias` — Lista todas as categorias cadastradas (`200 OK`)
* `GET /categorias/:id` — Detalha uma categoria e lista seus produtos vinculados (`200 OK` | `404 Not Found`)
* `POST /categorias` — Cadastra uma nova categoria (`201 Created` | `400 Bad Request`)
* `PUT /categorias/:id` — Renomeia uma categoria existente (`200 OK` | `400 Bad Request` | `404 Not Found`)
* `DELETE /categorias/:id` — Remove uma categoria vazia (`200 OK` | `400 Bad Request` | `404 Not Found`)

<br>

<details>
<summary><b>🔍 Ver exemplo de Payload JSON — Categorias</b></summary>

**Requisição (`POST /categorias`):**
```json
{
  "nome": "Perifericos Gamer"
}
```

**Resposta (`201 Created`):**
```json
{
  "mensagem": "Categoria cadastrada com sucesso!",
  "categoria": {
    "id": 6,
    "nome": "Perifericos Gamer"
  }
}
```
</details>

<br>

<hr>

### 🛒 Rotas de Produtos (`/produtos`)
<hr>

* `GET /produtos` — Lista o catálogo com suporte a filtros (`?nome=`, `?categoriaId=`, `?page=`, `?limit=`) (`200 OK`)
* `GET /produtos/:id` — Consulta os detalhes de um produto pelo ID (`200 OK` | `404 Not Found`)
* `POST /produtos` — Cadastra um novo produto (`201 Created` | `400 Bad Request` | `404 Not Found`)
* `PUT /produtos/:id` — Atualiza todos os dados de um produto (`200 OK` | `400 Bad Request` | `404 Not Found`)
* `PATCH /produtos/:id/estoque` — Movimenta entrada ou saída de unidades no estoque (`200 OK` | `400 Bad Request` | `404 Not Found`)
* `DELETE /produtos/:id` — Exclui um produto do inventário (`200 OK` | `404 Not Found`)

<br>

<details>
<summary><b>🔍 Ver exemplo de Payload JSON — Produtos e Tratamento de Erro</b></summary>

**Requisição (`POST /produtos`):**
```json
{
  "nome": "Teclado Mecanico RGB",
  "preco": 349.90,
  "quantidade": 15,
  "categoriaId": 3
}
```

**Resposta de Erro (`400 Bad Request`):**
```json
{
  "status": "erro",
  "codigo": 400,
  "mensagem": "Dados invalidos: preco e quantidade devem ser valores positivos."
}
```
</details>

<br>

<hr>

### 📈 Rota de Visualização Web (`/grafico`)
<hr>

* `GET /grafico` — Renderiza o Dashboard Web Interativo em HTML5/CSS3/JS (`200 OK` | `text/html`)

<br>

---
## 🖥️ 5. Central de Comando CLI (`test-api.sh`)
---

Interface textual interativa com caixas Unicode e **barra de telemetria ao vivo** no topo (status `ONLINE/OFFLINE`, total de itens, patrimônio financeiro em `R$` e alertas críticos), reunindo **35 operações**:

<hr>

* 📁 **Módulo `[1]` — Gestão de Categorias (6 operações):** Listagem com contagem, busca por nome, detalhamento com produtos, cadastro (`POST`), renomeação (`PUT`) e exclusão segura (`DELETE`).

<hr>

* 🔎 **Módulo `[2]` — Consultas e Filtros (8 operações):** Listagem geral, paginação, busca textual, filtro por categoria, faixa de preço, estoque crítico (`<= 10 un.`), ordenação por valor e detalhe por ID.

<hr>

* ✍️ **Módulo `[3]` — Cadastro e Edição (6 operações):** Inclusão unitária, cadastro em lote, edição completa (`PUT`), troca de categoria, duplicação de item e remoção (`DELETE`).

<hr>

* 📦 **Módulo `[4]` — Estoque e Reajustes (5 operações):** Entrada de mercadoria, baixa por venda, reposição automática de críticos, reajuste percentual unitário e reajuste em massa por categoria.

<hr>

* 📑 **Módulo `[5]` — Relatórios e Auditoria (4 operações):** Balanço financeiro, lista de compras urgentes, auditoria de logs HTTP (`200`, `400`, `404`) e exportação CSV.

<hr>

* 🔒 **Módulo `[6]` — Segurança e Estresse (6 operações):** Testes de JSON inválido, valores negativos, integridade referencial, rotas `404`, estresse de requisições e integridade do `database.json`.

<hr>

* 🌐 **Módulo `[7]` — Gráfico Interativo Web:** Exibe status da API e o link direto `http://10.85.198.243:1414/grafico`.

<hr>

* 📺 **Módulo `[8]` — Gráficos Full-Screen no Terminal:** Abre o dashboard analítico widescreen de 7 painéis.

<br>

---
## 📊 6. Business Intelligence & Dashboards
---

<hr>

### 🌐 Dashboard Web (`src/views/grafico.html`)
<hr>

* **KPIs Executivos:** Patrimônio Total (`R$`), Volume Físico (unidades), Total de Produtos e Alertas Críticos.
* **Gráficos Dinâmicos:** Comparativo de estoque por item, distribuição financeira por categoria e destaque visual para itens abaixo do mínimo.

<br>

<hr>

### 🖥️ Dashboard ASCII Widescreen (`dashboard_widescreen.sh`)
<hr>

Painel full-screen construído em Bash + `jq` com **7 gráficos simultâneos**:

* **`[1]` Estoque Físico por Produto:** Barras horizontais com alerta em **vermelho** para itens críticos (`<= 10 un.`).
* **`[2]` Patrimônio por Categoria:** Capital total imobilizado (`R$`) agrupado por categoria.
* **`[3]` Top 10 Maior Patrimônio:** Ranking dos produtos com maior valor acumulado em estoque.
* **`[4]` Top 10 Preços Unitários:** Ranking dos itens mais valiosos do catálogo.
* **`[5]` Saúde do Inventário & Logs HTTP:** Proporção de itens saudáveis vs. críticos e taxa de requisições `200` vs. `400/404`.
* **`[6]` Volume Físico Consolidado:** Distribuição percentual de unidades por categoria em largura total.
* **`[7A & 7B]` Curva ABC & Radar de Reposição:** Classificação financeira (**Classes A, B e C**) lado a lado com a fila prioritária de reposição urgente.

<br>

---
## ⚙️ 7. Engenharia de Dados (ETL) & Observabilidade
---

<hr>

* **Pipeline ETL (`exportar_dataset.sh`):**
  1. **Extract (`[FLUXO]`):** Consome `/produtos` e `/categorias` via `curl`.
  2. **Transform (`[TRANSF]`):** Cruza `categoriaId` com o nome da categoria via `jq`, calcula `valor_total_estoque` e classifica `status_estoque` (`CRITICO` ou `NORMAL`).
  3. **Load (`[FLUXO]`):** Exporta `dataset_analitico.csv` pronto para Python (Pandas), R, Excel ou Power BI.

<hr>

* **Logs Semânticos:** Padronização com tags `[FLUXO]`, `[TRANSF]` e `[ERRO]` configuradas com destaque de sintaxe no Vim e persistidas em `resultado_execucao.log`.

<br>

---
## 🚀 8. Instalação e Execução
---

<hr>

### Pré-requisitos
<hr>

* **Node.js** `18+` e **NPM**
* Utilitários Linux: `curl` e `jq`

<br>

<hr>

### 1️⃣ Clonar e preparar o projeto
<hr>

```bash
git clone [https://github.com/nbargas/Projeto_Final.git](https://github.com/nbargas/Projeto_Final.git)
cd Projeto_Final
npm install
chmod +x *.sh
```

<br>

<hr>

### 2️⃣ Iniciar o servidor (Local ou Nuvem)
<hr>

```bash
./iniciar.sh
```
* **Servidor Local (Genesis):** Acesse `http://10.85.198.243:1414/grafico`
* **Google Cloud Shell:** Abra **Visualização na Web** na porta `1414` e adicione `/grafico` ao final da URL.

<br>

<hr>

### 3️⃣ Executar os módulos CLI e BI
<hr>

```bash
./test-api.sh                 # Central de Comando TUI (35 operações)
./dashboard_widescreen.sh     # Dashboard BI Full-Screen no terminal
./exportar_dataset.sh         # Pipeline ETL -> dataset_analitico.csv
```

<br>

---
## 👥 9. Equipe e Licença
---

<hr>

* **Arthur Nunes** — Arquitetura MVC Back-end, API RESTful em Node.js/Express, Central de Comando CLI (TUI), Dashboards BI (Web & ASCII Widescreen) e Pipelines ETL.

<hr>

* **Lívia** — Documentação técnica, estruturação e formatação nas normas ABNT.

<hr>

Distribuído sob a licença **MIT**.