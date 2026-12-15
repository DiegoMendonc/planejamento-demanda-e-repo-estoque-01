# Dicionário de dados - versão 1

Modelo lógico para PostgreSQL, executado pelo DBeaver. Especifica o que será implementado; ainda não existem DDL, tabelas criadas ou dados completos. Ler junto com [premissas da simulação](premissas_simulacao.md) e os CSVs em `configuracoes/`.

## 1. Convenções para leitura

- **SKU:** código de um produto comercial; serão 600, de SKU0001 a SKU0600.
- **PK:** chave primária, impede repetição do mesmo registro. **FK:** chave estrangeira, conecta uma tabela a outra.
- **Obrigatório:** campo não aceita NULL. Zero é um valor conhecido; NULL significa ausente, inaplicável ou ainda não realizado, conforme indicado.
- `smallint`/`integer`/`bigint`: inteiros de diferentes capacidades; `numeric(p,s)`: decimal exato; `date`: data; `boolean`: verdadeiro/falso; `text`: texto; `timestamptz`: instante com fuso.
- Quantidades operacionais: `integer` não negativo, UN por SKU. Previsões: `numeric(18,6)` não negativo. Valores monetários: `numeric(14,2)`. Fatores/taxas: `numeric(12,6)`.
- Nomes de tabelas e campos em português, sem acentos. Valores de domínio em maiúsculas.
- Calendário usa datas comerciais; instantes técnicos de execução usam `timestamptz` e não alteram a demanda.
- **Todas as tabelas, exceto `execucoes`, incluem `execucao_id text NOT NULL`, FK para `execucoes`.** Todas as PKs e FKs abaixo incluem `execucao_id`, mesmo quando a coluna não é repetida na linha do campo. Uma relação nunca pode misturar execuções.

## 2. Camadas e relacionamentos

`simulacao`: schema privado para parâmetros, dimensões, fatos e resultados analíticos. Não expor tabelas detalhadas diretamente na Data API. Na etapa 6, materializar apenas resultados necessários ao dashboard em tabelas com RLS e permissões revisadas; o contrato dessas tabelas será definido com o painel.

```mermaid
erDiagram
    EXECUCOES ||--o{ CATEGORIAS : configura
    EXECUCOES ||--o{ UNIDADES : configura
    EXECUCOES ||--o{ CALENDARIO : delimita
    CATEGORIAS ||--o{ PRODUTOS : agrupa
    PRODUTOS ||--o{ PARAMETROS_SKU_FILIAL : possui
    UNIDADES ||--o{ PARAMETROS_SKU_FILIAL : localiza
    PARAMETROS_SKU_FILIAL ||--o{ DEMANDA_DIARIA : gera
    CALENDARIO ||--o{ DEMANDA_DIARIA : data
    PRODUTOS ||--o{ ESTOQUES_DIARIOS : controla
    UNIDADES ||--o{ ESTOQUES_DIARIOS : armazena
    PRODUTOS ||--o{ PEDIDOS : abastece
    PEDIDOS ||--o{ EVENTOS_PEDIDO : historico
    PEDIDOS |o--o{ MOVIMENTACOES : referencia
    PRODUTOS ||--o{ MOVIMENTACOES : movimenta
    DEMANDA_DIARIA ||--o{ DEVOLUCOES : origina
    DEVOLUCOES |o--o| MOVIMENTACOES : entrada
    CATEGORIAS ||--o{ INDICES_SAZONAIS : estima
    PARAMETROS_SKU_FILIAL ||--o{ DEMANDA_MENSAL : consolida
    DEMANDA_MENSAL ||--o{ PREVISOES_MENSAIS : avalia
    PARAMETROS_SKU_FILIAL ||--o{ PLANOS_REPOSICAO : planeja
```

Diagrama simplificado: os campos de execução participam de todas as relações. A relação de previsão com demanda mensal é lógica: previsões futuras não exigem que o realizado já exista. Datas de eventos, estoque e pedidos também referenciam o calendário quando estiverem no horizonte; promessas futuras podem ultrapassá-lo.

## 3. `execucoes` - controle da simulação

Uma linha por execução/cenário. PK `execucao_id`. Identificador da execução é diferente da versão da regra: repetir o piloto usa outro id com a mesma semente e versão.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| execucao_id | text | Sim | Ex.: PILOTO_V1_A, PILOTO_V1_B ou COMPLETA_V1 |
| versao_regras | text | Sim | SIM_V1 |
| semente | text | Sim | DEMANDA_600_V1 |
| cenario | text | Sim | HISTORICO ou POLITICA_PROPOSTA; segunda opção futura |
| data_inicio / data_fim | date | Sim | Horizonte efetivo; início <= fim |
| quantidade_skus | integer | Sim | 20 no piloto, 600 na execução completa |
| inicio_teste / fim_teste | date | Não | 2025-07-01 / 2025-12-31 na completa; NULL no piloto |
| intervalo_revisao_dias | smallint | Sim | 7 dias corridos |
| prazo_compra_dias | smallint | Sim | 14 dias corridos |
| seguranca_dias_abertos | smallint | Sim | 7 |
| prob_atraso_compra / prob_atraso_transferencia | numeric(12,6) | Sim | 0,10 / 0,05; entre 0 e 1 |
| atraso_compra_dias / atraso_transferencia_dias | smallint | Sim | 7 / 2 dias corridos |
| taxa_devolucao | numeric(12,6) | Sim | 0,02 |
| status | text | Sim | PLANEJADA, EM_GERACAO, GERADA, VALIDADA ou FALHOU |
| iniciada_em / finalizada_em | timestamptz | Não | Instantes da execução real; NULL até ocorrer |

Esses campos são separados no DDL, mesmo quando aparecem juntos para abreviar a tabela. A configuração de execução deve guardar uma cópia dos valores, não apenas depender dos CSVs mutáveis.

## 4. `categorias` - oito grupos de produtos

PK `(execucao_id, categoria_id)`. Fonte: `configuracoes/categorias.csv`.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| categoria_id | smallint | Sim | 1 a 8 |
| nome | text | Sim | Nome legível, único na execução |
| quantidade_skus | integer | Sim | Soma = 600 na execução completa |
| sku_inicial / sku_final | integer | Sim | Intervalos sem sobreposição; limites da configuração completa |
| custo_min_brl / custo_max_brl | numeric(14,2) | Sim | Positivos; máximo >= mínimo |
| amplitude_sazonal | numeric(12,6) | Sim | 0 <= amplitude < 1 |
| mes_pico | smallint | Sim | 1 a 12 |
| tendencia_anual | numeric(12,6) | Sim | Taxa da categoria: 0,03 significa 3% |

No piloto, manter as oito categorias e selecionar exatamente os ids: 1 a 10, 101, 102, 191, 192, 271, 272, 351, 421, 491 e 551. São 20 produtos, com todas as categorias e perfis de giro representados. Não renumerar os produtos. As quantidades configuradas são do catálogo completo; a contagem efetiva do piloto é verificada separadamente.

## 5. `produtos` - cadastro de 600 SKUs

PK `(execucao_id, sku_id)`. Unique `(execucao_id, codigo_sku)`. FK categoria.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| sku_id | integer | Sim | 1 a 600 |
| codigo_sku | text | Sim | SKU0001 a SKU0600 |
| descricao | text | Sim | Categoria + variante + embalagem fictícia |
| categoria_id | smallint | Sim | FK categorias |
| unidade_medida | text | Sim | UN; unidade comercial específica do SKU |
| embalagem_descricao | text | Sim | Descrição da peça/embalagem; não implica conversão de unidade |
| perfil_giro | text | Sim | ALTO, MEDIO, BAIXO ou INTERMITENTE; fórmula por id |
| demanda_base | numeric(12,6) | Sim | Taxa esperada em dia aberto na filial de referência |
| probabilidade_compra | numeric(12,6) | Sim | 0,08 intermitente; 1,00 demais |
| custo_unitario / preco_unitario | numeric(14,2) | Sim | Custos fixos e preço com acréscimo de 40% |
| multiplo_reposicao | integer | Sim | 1 ou 2, conforme perfil |
| ativo_desde | date | Sim | 2023-01-01 para todos os SKUs |

## 6. `unidades` - CD e cinco filiais

PK `(execucao_id, unidade_id)`. Unique código. Fonte: `configuracoes/unidades.csv`.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| unidade_id | smallint | Sim | 0 = CD; 1 a 5 = filiais |
| codigo / nome | text | Sim | CD01; F01 a F05; nomes legíveis |
| tipo | text | Sim | CD ou FILIAL |
| cidade_referencia | text | Sim | Contexto fictício da operação |
| fator_demanda | numeric(12,6) | Sim | Zero no CD; positivo nas filiais |
| prazo_transferencia_dias | smallint | Sim | Zero no CD; 1 a 4 nas filiais |
| prioridade_desempate | smallint | Sim | 1 a 5 nas filiais; zero no CD |

## 7. `calendario` - dias da operação

PK `(execucao_id, data)`. 1.096 linhas no histórico completo; datas adicionais podem ser calculadas para avaliar promessas futuras, sem criar fatos históricos além do horizonte.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| data | date | Sim | Dia |
| mes_referencia | date | Sim | Primeiro dia do mês |
| ano / mes / dia_semana_iso | smallint | Sim | Ano; 1 a 12; segunda=1 a domingo=7 |
| dia_aberto | boolean | Sim | Regra de fechamento didática |
| motivo_fechamento | text | Não | DOMINGO, ANO_NOVO ou NATAL; NULL se aberto; feriado tem prioridade na descrição |
| dia_revisao | boolean | Sim | Primeiro dia aberto da semana ISO, normalmente segunda |
| fator_semana | numeric(12,6) | Sim | 1,10 / 1,00 / 0,60; zero em dia fechado |
| promocao | boolean | Sim | Dias 10-16 de março e novembro |
| fator_promocao | numeric(12,6) | Sim | 1,30 quando promoção, senão 1,00 |

## 8. `parametros_sku_filial` - comportamento local

PK `(execucao_id, sku_id, filial_id)`. 3.000 linhas completas. FKs produto e unidade; a unidade deve ser FILIAL, validada na carga/consulta de integridade.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| sku_id | integer | Sim | Produto |
| filial_id | smallint | Sim | Unidade 1 a 5 |
| taxa_base_local | numeric(12,6) | Sim | demanda_base × fator_demanda; parâmetro verdadeiro da simulação |
| estoque_inicial | integer | Sim | Cobertura-base de 14 dias abertos, arredondada ao múltiplo |
| seguranca_dias_abertos | smallint | Sim | 7 |

Parâmetros verdadeiros não serão usados para prever os meses de teste. Servem à geração e à inicialização operacional explicitamente documentada.

## 9. `demanda_diaria` - demanda e atendimento

PK `(execucao_id, data, sku_id, filial_id)`. FKs calendário e combinação SKU/filial. Armazenar inclusive zeros. Uma venda agregada é identificada pela mesma chave; não há tabela separada de clientes ou notas fiscais nesta versão.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| data | date | Sim | Data da solicitação e atendimento |
| sku_id / filial_id | integer / smallint | Sim | Combinação existente |
| demanda_solicitada | integer | Sim | Demanda antes da limitação por estoque; alvo principal |
| quantidade_atendida | integer | Sim | Entre zero e demanda_solicitada |
| demanda_perdida | integer | Sim | demanda_solicitada - quantidade_atendida |
| ruptura | boolean | Sim | demanda_perdida > 0 |
| fator_sazonal_geracao / fator_tendencia / fator_ruido | numeric(12,6) | Sim | Evidência da geração; ruído = 1 para intermitentes |

Os fatores são diagnósticos do gerador, não entradas dos modelos de previsão.

## 10. `devolucoes` - retorno de vendas anteriores

PK `(execucao_id, devolucao_id)`, id `bigint`. Unique `(execucao_id, data_venda, sku_id, filial_id)`; no máximo uma devolução por venda agregada. FK da origem para demanda_diaria.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| devolucao_id | bigint | Sim | Identificador estável na execução |
| data_venda | date | Sim | Origem da venda |
| sku_id / filial_id | integer / smallint | Sim | Produto e local da venda |
| data_retorno | date | Sim | Próximo dia aberto a partir de venda + 7 dias corridos |
| quantidade | integer | Sim | > 0 e <= quantidade_atendida de origem |
| recebida | boolean | Sim | Verdadeiro se retorno já ocorreu no horizonte |

Não criar registro com quantidade zero. Retornos após o horizonte ficam previstos, sem movimentação de entrada histórica.

## 11. `pedidos` - compras e transferências

Uma linha por pedido de um SKU; sem cabeçalho multitem. PK `(execucao_id, pedido_id)`, id `bigint`; FKs produto, origem/destino. Fornecedor é virtual: origem NULL em COMPRA.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| pedido_id | bigint | Sim | Id estável |
| tipo | text | Sim | COMPRA ou TRANSFERENCIA |
| sku_id | integer | Sim | Produto |
| origem_id | smallint | Não | CD id 0 para transferência; NULL na compra |
| destino_id | smallint | Sim | CD na compra; filial na transferência |
| data_emissao | date | Sim | Dia de criação/revisão |
| data_despacho | date | Não | Saída física; data_emissao nas transferências confirmadas da versão 1; NULL antes do despacho |
| data_prevista_inicial | date | Sim | Promessa original, ajustada a dia aberto |
| data_recebimento | date | Não | Chegada realizada; NULL se pendente no fim da execução |
| quantidade | integer | Sim | > 0, múltiplo do produto |
| quantidade_recebida | integer | Sim | Zero ou quantidade, pois recebimento integral |
| status_final | text | Sim | CONFIRMADO, EM_TRANSITO ou RECEBIDO; retrato do fim do horizonte |

`status_final` e `data_recebimento` não devem ser usados diretamente em decisões passadas. Para saber o que era conhecido em uma data, consultar os eventos disponíveis até essa data. Confirmado/despachado além do corte não conta como entrada conhecida.

## 12. `eventos_pedido` - informação disponível no tempo

PK `(execucao_id, pedido_id, sequencia)`. FK pedido. Sequência define ordem se houver mais de um evento no mesmo dia.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| pedido_id | bigint | Sim | Pedido |
| sequencia | integer | Sim | 1, 2, ... |
| data_evento | date | Sim | Quando a informação passa a ser conhecida |
| tipo_evento | text | Sim | CONFIRMACAO, DESPACHO, REVISAO_PRAZO ou RECEBIMENTO |
| data_prevista_vigente | date | Sim | Promessa conhecida após este evento |
| status_vigente | text | Sim | CONFIRMADO, EM_TRANSITO ou RECEBIDO |

Pedido inicial gera confirmação; despacho e recebimento geram eventos próprios. Atraso só revisa a promessa na data inicialmente prometida. O estado conhecido no corte usa o último evento com data_evento <= corte, ordenado também por sequência.

## 13. `movimentacoes` - registro físico do estoque

PK `(execucao_id, movimentacao_id)`, id `bigint`. FKs produto, unidade e, quando aplicável, pedido ou devolução. Quantidade sempre positiva; sentido informa entrada/saída.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| movimentacao_id | bigint | Sim | Id estável |
| data | date | Sim | Dia do movimento físico |
| sequencia_dia | integer | Sim | Ordenação conforme sequência operacional |
| sku_id / unidade_id | integer / smallint | Sim | Produto e local do movimento |
| tipo | text | Sim | RECEBIMENTO_COMPRA, SAIDA_TRANSFERENCIA, ENTRADA_TRANSFERENCIA, VENDA ou DEVOLUCAO |
| sentido | text | Sim | ENTRADA ou SAIDA; compatível com tipo |
| quantidade | integer | Sim | > 0 |
| pedido_id | bigint | Não | Obrigatório nos três tipos de compra/transferência; NULL demais |
| devolucao_id | bigint | Não | Obrigatório em DEVOLUCAO; NULL demais |
| custo_unitario | numeric(14,2) | Sim | Custo fixo do produto |

Movimento VENDA referencia logicamente a demanda de mesma data, SKU e filial; uma saída diária agregada por combinação. Não gerar movimentos de quantidade zero. O saldo de abertura é armazenado em estoques_diarios no primeiro dia; não adicionar movimento de abertura e duplicar a quantidade.

## 14. `estoques_diarios` - saldo de fechamento

PK `(execucao_id, data, sku_id, unidade_id)`. FKs calendário, produto e unidade. CD e todas as filiais, inclusive dias sem movimento.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| data | date | Sim | Dia de fechamento |
| sku_id / unidade_id | integer / smallint | Sim | Produto e local |
| saldo_inicial | integer | Sim | Saldo final anterior; no primeiro dia, abertura calculada |
| entradas / saidas | integer | Sim | Soma das movimentações do dia por sentido |
| saldo_final | integer | Sim | inicial + entradas - saídas, sempre >= 0 |
| reservado_final | integer | Sim | Zero nesta versão; não confundir com estoque em trânsito |
| estoque_zerado | boolean | Sim | saldo_final = 0, mesmo sem demanda |

Estoque em trânsito é derivado de pedidos despachados e ainda não recebidos no corte; não somar ao saldo físico da rede como se estivesse disponível para venda.

## 15. `demanda_mensal` - consolidação para modelos

PK `(execucao_id, mes_referencia, sku_id, filial_id)`. Base derivada das tabelas diárias; 108.000 linhas na completa.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| mes_referencia | date | Sim | Primeiro dia do mês |
| sku_id / filial_id | integer / smallint | Sim | Produto e filial |
| demanda_solicitada / quantidade_atendida / demanda_perdida | bigint | Sim | Somas mensais dos respectivos campos diários |
| quantidade_devolvida | bigint | Sim | Soma dos retornos recebidos no mês, mesmo se venda ocorreu antes |
| vendas_liquidas | bigint | Sim | Atendida menos devolvida; pode ser negativa em casos extremos |
| dias_abertos | smallint | Sim | Quantidade de dias abertos no mês |
| dias_ruptura | smallint | Sim | Dias em que demanda_perdida > 0 |
| mes_completo | boolean | Sim | Todos os dias esperados de demanda estão presentes, incluindo zeros |

## 16. `indices_sazonais` - índices estimados, não verdadeiros

PK `(execucao_id, data_origem, categoria_id, mes_numero)`. FKs categoria. Doze índices por categoria e origem, usando apenas histórico anterior.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| data_origem | date | Sim | Primeiro dia do mês previsto |
| categoria_id / mes_numero | smallint | Sim | Categoria; mês 1-12 |
| indice | numeric(18,6) | Sim | > 0; média dos doze aproximadamente 1, tolerância de arredondamento |
| anos_validos | smallint | Sim | Anos completos com demanda positiva usados |
| status | text | Sim | ESTIMADO ou NEUTRO_SEM_BASE |
| corte_historico | date | Sim | data_origem - 1 dia |

## 17. `previsoes_mensais` - previsões e erros

PK `(execucao_id, data_origem, mes_previsto, sku_id, filial_id, modelo)`. Previsão com horizonte de um mês; data_origem = mes_previsto. FK combinação SKU/filial. Realizado só será anexado depois de encerrado o mês.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| data_origem / mes_previsto | date | Sim | Datas no primeiro dia do mês |
| sku_id / filial_id | integer / smallint | Sim | Produto e filial |
| modelo | text | Sim | MM3, SAZONAL_INGENUO ou MM3_SAZONAL |
| metodo_efetivo | text | Sim | Modelo efetivo ou alternativa por falta de histórico |
| quantidade_prevista | numeric(18,6) | Sim | >= 0, sem arredondar a inteiro |
| meses_historico | smallint | Sim | Número de meses completos usados |
| status | text | Sim | OK, HISTORICO_REDUZIDO ou SEM_HISTORICO |
| corte_historico | date | Sim | Um dia antes da origem |
| quantidade_realizada | bigint | Não | Demanda solicitada do mês; NULL até estar completa |
| erro / erro_absoluto | numeric(18,6) | Não | Previsto menos realizado e seu módulo |

MAE, WAPE e viés serão consultas agregadas, não médias de percentuais de cada linha. Resultados devem identificar modelo, grupo, corte e tratamento de demanda zero.

## 18. `planos_reposicao` - necessidade e quantidade viável

PK `(execucao_id, data_revisao, sku_id, filial_id, politica)`. Uma linha por revisão e combinação. `HISTORICA_28D` gera o histórico; `PREVISAO_MENSAL` será implementada na etapa 5 em execução separada.

| Campo | Tipo | Obrigatório | Descrição/regra |
|---|---|---|---|
| data_revisao | date | Sim | Dia de revisão semanal |
| sku_id / filial_id | integer / smallint | Sim | Produto e destino |
| politica | text | Sim | HISTORICA_28D ou PREVISAO_MENSAL |
| modelo | text | Não | Modelo na política proposta; NULL no histórico |
| corte_demanda | date | Sim | Dia anterior à revisão |
| taxa_diaria | numeric(18,6) | Sim | Taxa por dia aberto usada |
| fim_protecao | date | Sim | Revisão + prazo + intervalo de revisão, em dias corridos |
| dias_abertos_protecao | smallint | Sim | Dias abertos após revisão até fim_protecao |
| saldo_fisico / reservado / entradas_elegiveis | integer | Sim | Estado conhecido após vendas, antes de alocar despacho |
| posicao_estoque | integer | Sim | Físico - reservado + entradas elegíveis |
| estoque_seguranca / estoque_alvo | numeric(18,6) | Sim | Segurança de 7 dias abertos e alvo calculado |
| necessidade_bruta | numeric(18,6) | Sim | máximo(0, alvo - posição) |
| necessidade_arredondada | integer | Sim | Arredondamento para cima ao múltiplo |
| quantidade_viavel | integer | Sim | <= necessidade arredondada, limitada pelo CD e pelo múltiplo |
| necessidade_pendente | integer | Sim | Arredondada - viável |
| ordem_alocacao | integer | Sim | Prioridade efetiva no SKU/data |
| pedido_id | bigint | Não | Transferência criada se quantidade_viavel > 0 |

Compras do CD são calculadas pela regra documentada e armazenadas em pedidos/eventos. Um plano analítico específico do CD poderá ser acrescentado quando houver necessidade de exibir sua memória de cálculo; não usar filial_id=0 nesta tabela.

## 19. Regras de implementação e aceite

1. Criar tabelas dimensionais antes dos fatos; todas as FKs são compostas com execução.
2. Indexar filtros de execução, data, SKU e unidade; medir necessidade de particionamento após piloto. Índices acrescentam armazenamento.
3. Implementar CHECKs de domínio e não negatividade nas tabelas; regras entre tabelas e somas exigem consultas de validação adicionais.
4. Relacionamentos entre dois campos na mesma linha, como datas e origem/destino, devem ser validados; `CHECK` isolado não garante saldo acumulado.
5. Tornar derivados reproduzíveis: evitar edição manual de demanda_mensal, índices e previsões.
6. Medir o piloto e confirmar limites do banco antes da geração completa. Execução inicial não deve publicar dados nem conceder acesso ao navegador.
7. Manter consulta de validação em `validacoes/` para cada regra relevante das premissas. O dicionário está concluído como especificação; validação de dados só será marcada após execução real.
