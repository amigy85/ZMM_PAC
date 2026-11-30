# Roteiro de demonstração — PAC (ambiente DEV)

**Sistema:** HCB DEV (`vhhdbcbdci` / mandante 010) · **Público:** dono do processo (Aprovisionamento) · **Âmbito:** só DEV.

> Estado verificado via ARC-1 (2026-11-30): todos os objectos activos em DEV; **74/74 testes ABAP Unit verdes** (catálogo 36, itens 31, integração PR 7); gancho do ME51N (`ZCL_IM_ME_PROCESS_REQ_CUST~CHECK`) ligado ao validador PAC.

Demonstram-se **3 fluxos**: (1) carregar o catálogo PAC, (2) carregar itens de planeamento, (3) impedir requisições de compra sem atribuição PAC válida.

---

## 0. Preparação (fazer antes da sessão)

1. **Ficheiros no posto de trabalho** (já prontos nesta pasta, em CSV UTF-8… na verdade **Windows-1252**, que é o que o upload lê):
   - Catálogo válido: `docs/demo/demo_catalogo.csv` (3 categorias, 5 subcategorias, ano 2026)
   - Itens válidos: `docs/demo/demo_itens.csv` (4 itens, dados-mestre reais da HCB)
   - Ficheiros de erro já existentes em `docs/testes/`: `formato_invalido.csv`, `duplicados.csv`, `relacao_invalida.csv`, `dois_anos.csv` (catálogo) e `item_erros.csv` (itens)
2. **Ano:** os ficheiros usam **2026**. A regra aceita o ano corrente e o seguinte; se a sessão for já em 2027, troque a coluna `ANO` para 2027.
3. **Autorização:** utilizador com o objecto `ZMM_PAC` — `ACTVT 03` (simular) e `01` (gravar).
4. **Lançador:** transacção **`ZMM_PAC`** (menu com os botões) ou as transacções directas `ZMM_PAC_UPLOAD` e `ZMM_PAC_ITEM_UPLOAD`.
5. **Para o happy-path do passo 3 (ME51N)**, é preciso ter **um item PAC em estado `A`**. O upload cria os itens em `D` (rascunho); a passagem a `A` é a *manutenção* (mudança 3, ainda por construir), por isso **em DEV faz-se por SE16N** — instrução no passo 3.0.
6. Opcional, para mostrar "antes/depois": abrir SE16N nas tabelas `ZMM_PAC_CATG`, `ZMM_PAC_SUBCATG`, `ZMM_PAC_ITEM`.

---

## 1. Catálogo PAC — transacção `ZMM_PAC_UPLOAD`

**Mensagem-chave:** o sistema **nunca grava com erros** e **nunca grava parcialmente**; o upload **só cria** (não altera registos existentes).

| # | Passo | O que mostrar |
|---|---|---|
| 1.1 | Abrir `ZMM_PAC_UPLOAD`. Ficheiro = `demo_catalogo.csv`, modo **Simulação** (por omissão) | ALV com estatísticas: **3 categorias novas, 5 subcategorias novas, 0 erros**; mensagem `060`. **Nada é gravado** (confirmar em SE16N que `ZMM_PAC_CATG` não mudou). |
| 1.2 | Repetir em **Simulação** com um ficheiro de erro, p.ex. `docs/testes/duplicados.csv` ou `formato_invalido.csv` | ALV mostra os erros (subcategoria duplicada / formato de código inválido); gravação impedida. Reforça "deixa ver tudo o que está mal, sem risco". |
| 1.3 | Voltar a `demo_catalogo.csv`, mudar para modo **Gravação** e executar | **Popup de confirmação** (`066`) → **Sim** → mensagem `062` com o nº de categorias/subcategorias criadas. Em SE16N: registos criados, `STATUS = A`, `ERNAM/ERDAT/ERZET` preenchidos, validade `01.01.2026–31.12.2026`. |
| 1.4 | Executar **a mesma gravação outra vez** | Mensagem `065` (idempotência): nada criado, nada duplicado — tudo classificado como já existente/idêntico. |

**Destacar:** validação completa antes de gravar · gravação atómica (tudo ou nada) · bloqueio exclusivo por ano · auditoria automática.

---

## 2. Itens de planeamento PAC — transacção `ZMM_PAC_ITEM_UPLOAD`

**Mensagem-chave:** os itens ligam-se ao catálogo e aos **dados-mestre reais** (centro, conta-razão, moeda, unidade); numeração automática; mesma gravação atómica.

| # | Passo | O que mostrar |
|---|---|---|
| 2.1 | Abrir `ZMM_PAC_ITEM_UPLOAD`. Ficheiro = `docs/testes/item_erros.csv`, **Simulação** | ALV com erros variados: `080` subcategoria inexistente no catálogo, `090` moeda, `091` unidade, `093` centro, `095` conta-razão inexistentes. Mostra a validação contra dados-mestre. |
| 2.2 | Ficheiro = `demo_itens.csv`, **Simulação** | **4 itens novos, 0 erros**; mensagem `060`. Nada gravado. |
| 2.3 | Mudar para **Gravação**, confirmar o popup | Mensagem `086`. Em SE16N `ZMM_PAC_ITEM`: `PAC_ITEM` numerado automaticamente (00001, 00002, …), `STATUS = D`, `VALOR`/`MOEDA`/`CENTRO`/`SAKNR` preenchidos, `PAC_CAT` derivado da subcategoria. |

**Destacar:** a subcategoria tem de existir no catálogo e a categoria-mãe estar activa · dados-mestre validados contra o sistema (SONG/MPM, MZN, contas HCB) · numeração por intervalo · atómico.

> Os itens nascem em **`D` (rascunho)** — é o esperado. A promoção a `A` (utilizável) é a manutenção (mudança 3).

---

## 3. Uso em requisição de compra — `ME51N` (bloqueio PAC)

**Mensagem-chave:** quando a requisição é do tipo que exige PAC, o sistema **impede a gravação** sem uma atribuição PAC válida — sem tocar na lógica legada.

### 3.0 Preparação imediata (happy-path)
Em **SE16N**, tabela `ZMM_PAC_ITEM`: escolher a linha de **`PAC-E065.1`, item `00001`** e mudar `STATUS` de `D` para **`A`** (gravar). *(Em DEV; na solução final isto é a manutenção — mudança 3.)*

### 3.1 Tornar o PAC obrigatório
Criar uma requisição em **ME51N**. No **cabeçalho**, pôr o campo **`ZMANB`** com um valor que exija PAC (p.ex. `CP`, `CL`, `AD` ou `DF`; `NS`/vazio = não exige).

Os campos PAC do **item** — `PAC_YEAR`, `PAC_CAT`, `PAC_SUBCAT`, `PAC_ITEM` — aparecem nos **dados do cliente do item** (confirmar o separador no ecrã).

| # | Cenário | Preencher | Resultado esperado |
|---|---|---|---|
| 3.2 | **Sem atribuição** (obrigatória) | Item sem campos PAC | **Erro `ZMM_PAC 104`** — atribuição PAC obrigatória em falta; não grava |
| 3.3 | **Item inexistente** | Ano 2026, Subcat `PAC-E065.1`, Item `99999` | **Erro `100`** — item PAC não existe |
| 3.4 | **Item em rascunho** | Ano 2026, Subcat `PAC-E066.1`, o item `00001` dessa subcat (ainda em `D`) | **Erro `103`** — estado não utilizável |
| 3.5 | **Incoerência de categoria** | Subcat/categoria que não batem certo | **Erro `101`** |
| 3.6 | **Sucesso** | Ano 2026, Subcat `PAC-E065.1`, Item `00001` (o que pôs em `A` no 3.0), categoria coerente | **Grava sem erro PAC** ✅ |

**Destacar:** a validação corre no `CHECK` do BAdI de requisições (entrega por transporte, pacote `ZMM`) · bloqueia o *save* · a obrigatoriedade é controlada pelo `ZMANB` do cabeçalho · as validações legadas (centro de custo `047`, consistência `013/014/015/016`, etc.) continuam intactas.

---

## Mensagens de referência (classe `ZMM_PAC`)

- **Catálogo:** `060` simulação, `062` gravado, `065` idempotência, `066` confirmação, `061` existem erros.
- **Itens:** `060` simulação, `086` gravado, `080`–`095` validações.
- **Requisição (ME51N):** `100` item inexistente · `101` incoerência ano/cat/subcat · `102` categoria inactiva · `103` estado não utilizável · `104` atribuição obrigatória em falta.

---

## O que dizer com honestidade sobre o estado (fecho da sessão)

- **Só DEV** por agora — QAS e PRD ainda por transportar.
- O item nasce em **`D`**; a promoção a `A` e as correcções de descrição/estado são a **manutenção (mudança 3)**, ainda por construir — hoje simulada por SE16N.
- Ainda por construir: **consulta do catálogo (mudança 2)** e **relatório de execução planeado × comprometido × executado (mudança 6)**.
- Já construído e testado: catálogo (upload), itens (upload) e o bloqueio PAC no ME51N — **74 testes unitários verdes**.
