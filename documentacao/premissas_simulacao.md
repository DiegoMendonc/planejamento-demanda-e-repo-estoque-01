# Premissas da simulação - versão 1

Documento de especificação. Os números abaixo são hipóteses didáticas, não estatísticas do setor. A implementação será feita em PostgreSQL pelo DBeaver, sem Python. Nenhuma base completa ou tabela foi gerada nesta etapa.

## 1. Rede e calendário

| Parâmetro | Regra |
|---|---|
| Identificador da simulação | `SIM_V1`, semente textual `DEMANDA_600_V1` |
| Período | 01/01/2023 a 31/12/2025, inclusive: 1.096 dias |
| Testes de previsão | Julho a dezembro de 2025; seis origens, um mês à frente |
| Rede | Um CD (id 0) e cinco filiais (ids 1 a 5) |
| Sortimento | Todos os 600 SKUs em todas as filiais durante todo o período |
| Cadência | Demanda diária, previsão mensal e reposição semanal |
| Operação | Segunda a sábado; fechado aos domingos, em 1º de janeiro e 25 de dezembro |
| Calendário | Didático; não reproduz todos os feriados nacionais, estaduais e municipais |
| Moeda e quantidade | BRL, preços fixos; unidade comercial inteira `UN` por SKU |
| Unidade comercial | Uma peça ou embalagem fechada descrita no produto; sem conversão de kg, metros ou litros |

Os nomes e cidades em [unidades.csv](../configuracoes/unidades.csv) apenas dão contexto à rede fictícia. Prazos são hipóteses, não cotações de transporte. Os fatores das filiais somam 5,00; representam diferenças relativas à filial de referência (fator 1,00).

Volumes densos esperados: 600 × 5 × 1.096 = **3.288.000** linhas de demanda; 600 × 6 × 1.096 = **3.945.600** linhas de estoque diário; 600 × 5 × 36 = **108.000** linhas mensais. São estimativas de linhas, não de espaço em disco. Movimentações e pedidos acrescentam registros. Começar com piloto de 20 SKUs de janeiro a março de 2023, mantendo as cinco filiais e o CD. Medir capacidade e tempo antes de ampliar.

## 2. Catálogo e giro

Os intervalos em [categorias.csv](../configuracoes/categorias.csv) cobrem exatamente os ids 1 a 600. Código `SKU0001` a `SKU0600`; descrição fictícia composta por categoria, variante e embalagem. Não usar marca real.

O perfil de giro é fixo e conhecido na simulação, sem ser uma classificação ABC calculada a partir de vendas futuras. Para `r = (sku_id - 1) % 10`: r 0-1 = ALTO; 2-4 = MEDIO; 5-7 = BAIXO; 8-9 = INTERMITENTE. Como cada categoria tem quantidade múltipla de dez, a composição é exata: 120, 180, 180 e 120 SKUs, respectivamente.

As faixas estão em [perfis_giro.csv](../configuracoes/perfis_giro.csv). Para os três primeiros perfis, `demanda_base` é uma taxa esperada por dia aberto, na filial de referência, antes dos outros fatores. Para INTERMITENTE, a base é 0,24 = probabilidade 0,08 × lote médio 3; a geração usa ocorrência e lote separados.

O custo unitário é sorteado deterministicamente dentro da faixa da categoria, arredondado a centavos. Preço = custo × 1,40, arredondado a centavos (acréscimo sobre custo, não margem de 40%). Múltiplo de compra/transferência: 1 UN para ALTO e MEDIO; 2 UN para BAIXO; 1 UN para INTERMITENTE. Sem desconto, inflação, tributação ou capacidade volumétrica nesta versão.

## 3. Geração determinística em SQL

Não depender da sequência de chamadas a `random()`. Cada variável terá uma chave textual estável com semente, SKU, unidade, data ISO e nome da variável, separados por `|`. Exemplo: `DEMANDA_600_V1|12|3|2024-01-02|ruido`.

Regra planejada: calcular MD5 dessa chave, interpretar os primeiros oito caracteres hexadecimais como inteiro sem sinal de 32 bits `n` e converter `u = (n + 0,5) / 4294967296`. Assim, 0 < u < 1. Não usar MD5 para senhas: aqui serve apenas à reprodução dos dados fictícios. A função SQL e seus testes serão implementados na etapa 2. Nomes de variáveis distintos geram fluxos distintos; não há alegação de independência estatística perfeita.

Reexecuções com as mesmas regras e parâmetros devem reproduzir as mesmas chaves e valores. Cada execução terá id próprio e versão de regras; não misturar resultados entre execuções. Scripts deverão falhar ou exigir seleção explícita antes de substituir uma execução já existente, sem `TRUNCATE` indiscriminado.

## 4. Demanda diária

Índice sazonal verdadeiro da geração, por categoria e mês m:

```text
sazonalidade = 1 + amplitude × cos(2 × pi × (m - mes_pico) / 12)
tendencia = (1 + taxa_anual) ^ ((data - 2023-01-01) / 365,25)
fator_semana = 1,10 na segunda; 1,00 de terça a sexta; 0,60 no sábado
fator_promocao = 1,30 nos dias 10 a 16 de março e de novembro; 1,00 nos demais
ruido = 0,60 + 0,80 × u_ruido
```

Datas fechadas têm demanda zero. Os índices acima modelam preferências fictícias, sem relação causal comprovada com as categorias. O padrão sazonal tem média 1 nos doze meses; efeitos de dias abertos são tratados separadamente.

Para ALTO, MEDIO e BAIXO:

```text
taxa = demanda_base × fator_filial × sazonalidade × tendencia
       × fator_semana × fator_promocao × ruido
demanda_solicitada = floor(taxa) + (1 se u_arredondamento < parte_fracionaria(taxa), senão 0)
```

Para INTERMITENTE, probabilidade do evento = mínimo(0,95; 0,08 × fator_filial × sazonalidade × tendencia × fator_semana × fator_promocao). Havendo evento, quantidade = 1 + floor(5 × u_lote); caso contrário, zero. Não multiplicar a probabilidade pelo ruído desta fórmula.

## 5. Variável prevista e tratamento das vendas

**Alvo principal:** soma mensal de `demanda_solicitada`, por SKU e filial. Ela é conhecida por construção e não é limitada pelo estoque. As três previsões usam o mesmo alvo e apenas datas anteriores à origem.

```text
venda_atendida = mínimo(demanda_solicitada, saldo disponível antes da venda)
demanda_perdida = demanda_solicitada - venda_atendida
ruptura = demanda_perdida > 0
```

Demanda não atendida é venda perdida, sem reserva ou entrega futura ao cliente. Por isso, compromissos de clientes são zero na versão 1. Registrar dias com estoque zero separadamente de ruptura: estoque zero sem demanda não implica demanda perdida.

Devoluções retornam ao estoque no próximo dia aberto a partir de sete dias corridos após a venda de origem. Quantidade por venda diária = arredondamento probabilístico de 2% da quantidade atendida, limitado à própria venda. São integralmente aproveitáveis nesta versão. O registro deve referenciar a venda de origem. Não subtrair devolução de `demanda_solicitada`; apresentar vendas brutas, devoluções e vendas líquidas em campos distintos.

Não usar demanda perdida realizada, índices verdadeiros da geração ou parâmetros futuros como entrada dos modelos. O uso de demanda solicitada histórica é uma vantagem explícita da simulação. Futuro estudo baseado apenas em vendas exigirá outro cenário, com avaliação separada, e não será apresentado como já entregue.

## 6. Sequência operacional diária

1. Transportar o saldo final anterior para o saldo inicial.
2. Receber compras e transferências com chegada no dia; entrada efetiva somente em dia aberto.
3. Receber devoluções com retorno no dia.
4. Gerar a demanda nas filiais e atender até o saldo físico disponível.
5. Nas segundas-feiras abertas, revisar necessidade das filiais; se a segunda for fechada, revisar no primeiro dia aberto seguinte da mesma semana.
6. Alocar estoque do CD e despachar transferências confirmadas. A saída do CD acontece no despacho; a entrada da filial acontece na chegada. Não criar estoque em trânsito no saldo físico de nenhuma unidade.
7. Revisar compras do CD no mesmo dia de revisão, após os despachos; criar pedidos com chegada futura.
8. Fechar os estoques e os saldos dos pedidos. Manter eventos após 31/12/2025 como pedidos pendentes, sem fabricar recebimentos dentro do histórico.

Para pedidos, manter data de emissão, previsão inicial, previsão revisada e data real. Atualizações da previsão precisam de eventos datados: decisões históricas só podem usar o último evento conhecido naquela data. Atrasos futuros não ficam disponíveis ao planejador antecipadamente.

## 7. Política histórica de abastecimento

O histórico será produzido com política simples e causal, antes de avaliar os modelos mensais. Para cada filial/SKU, taxa histórica de reposição = demanda solicitada nos 28 dias corridos anteriores dividida pelos dias abertos nesse intervalo. No começo do histórico, sem 28 dias completos, usar a média nos dias abertos já observados; sem observação, usar a taxa-base × fator da filial.

Em uma revisão no fim do dia, usar somente dados até o dia anterior. Estoque-alvo = taxa histórica × dias abertos do período de proteção + taxa histórica × 7 dias abertos de segurança. Período de proteção = prazo de transporte em dias corridos + 7 dias corridos de revisão; contar dias abertos entre o dia seguinte e o fim desse período, inclusive.

Estoque inicial: filiais recebem taxa-base × fator da filial × 14 dias abertos, arredondado para cima ao múltiplo; CD recebe a soma das taxas-base das filiais × 28 dias abertos por SKU, também arredondada. São saldos de abertura identificados, sem compra retroativa fictícia.

Prazo-base de transferência: conforme `unidades.csv`, de 1 a 4 dias corridos. Em 5% dos pedidos, atraso de dois dias corridos, comunicado na data inicialmente prometida. Compras do fornecedor virtual: 14 dias corridos; 10% atrasam sete dias corridos, comunicados na promessa inicial. Deslocar previsão/chegada em dia fechado para o próximo dia aberto. Pedidos são recebidos integralmente; sem recebimento parcial nesta versão.

Compra do CD: revisão semanal, taxa = soma das taxas históricas das filiais por SKU. Proteção de 14 + 7 dias corridos, mais segurança de sete dias abertos. Considerar entradas confirmadas elegíveis, estoque físico e pedidos de transferência já comprometidos. Fornecedor virtual tem capacidade ilimitada; o CD tem estoque limitado. Não há transferências entre filiais.

Em falta no CD: ordenar filiais por menor cobertura (saldo da filial / taxa histórica; taxa zero recebe cobertura infinita), depois por prioridade de desempate e id. Atender sequencialmente até a necessidade de cada filial, arredondando a quantidade viável para baixo ao múltiplo. Necessidade não alocada não vira reserva nem pedido oculto; será recalculada na próxima revisão. Risco de desabastecimento não precisa atingir percentual predeterminado: registrar o resultado, não manipular pedidos para obter uma conclusão.

Posição = saldo físico - reserva para despacho + recebimentos confirmados até o fim da proteção. Reservas existem apenas entre confirmação e despacho, sem dupla dedução do saldo; no fechamento diário da versão 1 serão zero, pois todos os despachos confirmados do dia serão concluídos.

## 8. Previsão mensal e avaliação

- Origem = primeiro dia do mês previsto; corte de informação = último dia do mês anterior.
- MM3: média dos totais de demanda dos três meses anteriores, incluindo zeros verdadeiros.
- Sazonal ingênuo: total do mesmo mês do ano anterior.
- MM3 sazonal: usar taxas por dia aberto; dessazonalizar os três meses anteriores, fazer a média e aplicar o índice do mês previsto e os dias abertos do mês previsto.
- Índices estimados: usar apenas anos completos anteriores à origem. Para cada categoria/ano, dividir a taxa diária de cada mês pela taxa diária anual; tirar a média desses quocientes por mês e normalizar os doze índices para média 1. Anos/categorias de demanda zero são excluídos; menos de dois anos completos válidos ou índice não positivo usa índice 1, com motivo registrado. Essa normalização reduz diferenças de nível entre anos, mas não remove perfeitamente tendência dentro do ano.
- Não copiar o índice verdadeiro do gerador para a previsão. Nos seis testes de 2025, os anos completos elegíveis são 2023 e 2024.
- MM3 exige três meses completos; sem histórico suficiente, média dos meses completos disponíveis; sem mês completo, previsão zero com status `SEM_HISTORICO`. O sazonal ingênuo usa MM3 como alternativa quando não houver mês do ano anterior. Registrar método efetivo.
- Não arredondar previsões antes de calcular erros. Arredondar somente pedidos aos múltiplos.
- MAE por SKU/filial e por grupos de mesma unidade; WAPE e viés com divisão por zero retornando NULL. Agregação entre produtos heterogêneos é indicativa e não comparável fisicamente; publicar também WAPE ponderado por custo fixo, com rótulo explícito.
- O efeito operacional da política proposta exige outra execução com mesma demanda externa e mesmos fluxos aleatórios de fornecimento, além da política histórica. Não inferir redução de ruptura apenas por menor erro de previsão.

## 9. Critérios de validação da futura geração

- Exatamente 600 códigos únicos, oito categorias, cinco filiais e um CD.
- Quantidades por categoria e giro iguais aos CSVs; todos os SKUs ativos desde o início.
- Demanda = venda atendida + demanda perdida; devoluções nunca excedem a venda de origem.
- Saldo final = inicial + entradas - saídas; saldo inicial do dia seguinte igual ao final anterior.
- Estoques, quantidades e pedidos não negativos; estoque em trânsito conciliado com pedidos despachados e não recebidos.
- Transferências têm uma saída e uma entrada, vinculadas ao mesmo pedido, em datas compatíveis; pedidos além do horizonte permanecem abertos.
- Nenhuma venda em dia fechado ou no CD; nenhuma chegada antes de despacho/emissão.
- Resultados idênticos por chave ao executar o piloto duas vezes com os mesmos parâmetros.
- Treinamento e informação disponível respeitam cada data de corte.

## 10. Referências técnicas e implementação

Utilizar tipos, funções de datas, séries e expressões do PostgreSQL compatíveis com a versão disponível no Supabase; registrar `version()` antes de implementar. DBeaver será o editor e executor, sem sintaxe exclusiva de comandos do terminal `psql`.

- [Funções matemáticas PostgreSQL](https://www.postgresql.org/docs/current/functions-math.html)
- [Funções de texto PostgreSQL, incluindo MD5](https://www.postgresql.org/docs/current/functions-string.html)
- [Geração de séries PostgreSQL](https://www.postgresql.org/docs/current/functions-srf.html)

Os documentos e CSVs são a fonte de especificação. Não são scripts executáveis de criação de tabelas. A etapa 2 implementará e medirá primeiro o piloto; limites de capacidade podem exigir uma estratégia de carga em lotes, sem alterar o horizonte ou número de SKUs silenciosamente.
