# Spec Delta

## Purpose

A manutenção do catálogo PAC permite a um gestor autorizado corrigir descrições e
operar o ciclo de vida de status de categorias (`A/I`) e itens (`D/A/B/C/F`), com
transições controladas por matriz, motivo registado, auditoria e atomicidade — sem
criar nem eliminar entradas.

## ADDED Requirements

### Requirement: REQ-40 — Autorização da manutenção
O sistema DEVE (MUST) exigir a autorização de manutenção (objecto `ZMM_PAC`, `ACTVT 02`)
para qualquer alteração de descrição ou status, verificada antes de ler ou bloquear os
dados; a consulta (`ACTVT 03`) não permite gravar.

#### Scenario: utilizador sem ACTVT 02
- **GIVEN** um utilizador com `ACTVT 03` e sem `ACTVT 02`
- **WHEN** tenta gravar uma alteração na manutenção
- **THEN** é apresentada a mensagem de não autorizado e nada é alterado

### Requirement: REQ-41 — Correcção de descrição
O sistema DEVE (MUST) permitir alterar a descrição de uma categoria, subcategoria ou
item existente, e NÃO DEVE (MUST NOT) alterar a chave nem a auditoria de criação
(`ERNAM/ERDAT/ERZET`).

#### Scenario: corrigir descrição de categoria
- **GIVEN** a categoria `PAC-E065` de 2026 com descrição com um erro
- **WHEN** o gestor grava uma nova descrição
- **THEN** a descrição é actualizada
- **AND** `ERNAM/ERDAT/ERZET` mantêm-se e `AENAM/AEDAT` passam a registar quem alterou

### Requirement: REQ-42 — Transições de status da categoria
O sistema DEVE (MUST) permitir apenas as transições de status da categoria previstas na
matriz (`A→I`, `I→A`, `A→A`, `I→I`) e aplicar a transição ao registo.

#### Scenario: inactivar categoria
- **GIVEN** a categoria `PAC-E065` em estado `A`
- **WHEN** o gestor a transita para `I` com motivo
- **THEN** o estado passa a `I` e o motivo fica registado

### Requirement: REQ-43 — Transições de status do item
O sistema DEVE (MUST) permitir apenas as transições de status do item previstas na
matriz (`D→A`, `D→C`, `A→B`, `B→A`, `A→C`, `A→F`, `B→C`, `D→D`) e aplicar a transição.

#### Scenario: promover item a activo
- **GIVEN** o item `00001` de `PAC-E065.1`/2026 em estado `D`
- **WHEN** o gestor o transita para `A`
- **THEN** o estado passa a `A` e o item torna-se utilizável em requisições (REQ-32)

#### Scenario: bloquear item activo
- **GIVEN** um item em estado `A`
- **WHEN** o gestor o transita para `B` com motivo
- **THEN** o estado passa a `B`

### Requirement: REQ-44 — Transição inválida rejeitada
O sistema DEVE (MUST) rejeitar qualquer transição de status fora da matriz, indicando os
estados de origem e destino, sem alterar o registo.

#### Scenario: transição não permitida
- **GIVEN** um item em estado `F` (fechado)
- **WHEN** o gestor tenta transitá-lo para `A`
- **THEN** é registado erro de transição inválida e o estado mantém-se `F`

### Requirement: REQ-45 — Motivo obrigatório e registado
O sistema DEVE (MUST) exigir um motivo nas transições que o requerem (categoria `A→I` e
`I→A`; item `→B`, `→C`, `→F`) e DEVE (MUST) registar o motivo com o estado de origem, o
estado de destino, o utilizador e o instante.

#### Scenario: transição sem motivo
- **GIVEN** uma transição de item `A → C`
- **WHEN** o gestor grava sem preencher o motivo
- **THEN** é registado erro de motivo obrigatório e a transição não ocorre

#### Scenario: motivo registado
- **GIVEN** uma transição de item `A → F` com motivo preenchido
- **WHEN** o gestor grava
- **THEN** o estado passa a `F` e fica um registo auditável com motivo, origem `A`, destino `F`, utilizador e instante

### Requirement: REQ-46 — Atomicidade e bloqueio por ano
O sistema DEVE (MUST) obter o bloqueio exclusivo do ano antes de gravar e DEVE (MUST)
gravar todas as alterações de uma operação ou nenhuma.

#### Scenario: ano bloqueado por outro utilizador
- **GIVEN** um upload ou manutenção do PAC 2026 em curso por outro utilizador
- **WHEN** o gestor tenta gravar uma manutenção de 2026
- **THEN** é apresentada a mensagem de ano bloqueado e nada é alterado

### Requirement: REQ-47 — Coerência a jusante
A manutenção DEVE (MUST) preservar as regras já definidas: uma categoria em `I` impede
subcategorias/itens novos e o uso em requisições; um item só é utilizável em requisições
quando está em `A`.

#### Scenario: categoria inactivada deixa de ser utilizável
- **GIVEN** a categoria `PAC-E065` transitada para `I`
- **WHEN** uma requisição referencia um item dessa categoria
- **THEN** o bloqueio PAC do ME51N rejeita a atribuição (REQ-31/REQ-34)
