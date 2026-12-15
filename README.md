# Planejamento de Demanda e Reposição de Estoques

Projeto de portfólio de **Supply Chain e análise de dados**, com previsão de demanda por média móvel e sazonalidade e sugestão de reposição para cinco filiais.

**Autor:** Diego Felipe Gonçalves Mendonça  
**Status:** planejamento inicial; implementação ainda não iniciada.  
**Publicação prevista:** repositório no GitHub, dashboard no Lovable e apresentação dos resultados no LinkedIn.

> Todos os dados serão sintéticos. A empresa, os produtos e as operações serão fictícios. Resultados de simulação não representam ganhos comprovados de uma empresa real.

## 1. Objetivo e problema de negócio

Responder à pergunta: **quanto cada filial precisa repor, considerando a demanda prevista, a sazonalidade, o estoque disponível e o prazo de entrega?**

O projeto conectará dados operacionais, previsão de demanda e decisões de abastecimento. Os resultados deverão permitir comparar métodos de previsão, identificar riscos de ruptura e excesso e priorizar necessidades de reposição.

O cenário inicial será uma distribuidora de materiais de construção e manutenção. A estrutura dos cálculos deverá permitir adaptação a outros segmentos, mediante revisão das unidades, do calendário, dos prazos e do comportamento de demanda.

## 2. Escopo inicial

| Item | Definição inicial |
|---|---|
| Rede | Um centro de distribuição (CD) e cinco filiais |
| Catálogo | 600 SKUs, inicialmente distribuídos em oito categorias |
| Histórico | 36 meses completos de operações diárias |
| Previsão | Mensal, por SKU e filial |
| Reposição | Revisão semanal das necessidades das filiais |
| Abastecimento | Transferências do CD para as filiais; entradas de fornecedores no CD |
| Modelos | Média móvel de três meses, sazonal ingênuo e média móvel ajustada à sazonalidade |
| Avaliação | Últimos seis meses reservados para testes sucessivos |
| Visualização | Dashboard no Lovable |

As datas exatas do histórico, as categorias, os parâmetros e as distribuições estatísticas serão definidos antes da geração. A base diária terá até 3.000 combinações SKU-filial por dia: o volume dependerá do calendário e da estratégia de armazenamento dos registros sem movimento.

### Fora da primeira versão

- Integração com ERP real e atualização operacional em tempo real.
- Otimização de rotas, fretes e capacidade física dos veículos.
- Modelos avançados de machine learning.
- Execução automática de pedidos de compra ou transferências.
- Comprovação de economia financeira real.

## 3. Ferramentas e responsabilidades

| Ferramenta | Uso planejado |
|---|---|
| Python | Gerar dados reproduzíveis, validar a base e apoiar a avaliação dos modelos |
| SQL | Consolidar o histórico, calcular previsões, indicadores e sugestões de reposição |
| Google Sheets | Conferir uma amostra de 10 a 20 SKUs e explicar as fórmulas |
| Lovable | Construir a interface de exploração dos resultados |
| GitHub | Versionar código, documentação e evidências do projeto |

O banco SQL e a forma de conexão do dashboard ainda serão escolhidos. O Google Sheets receberá uma amostra e resultados agregados, evitando carregar toda a base diária. Credenciais e arquivos com segredos não deverão ser publicados.

### Fluxo planejado

```mermaid
flowchart LR
    A[Premissas e parâmetros] --> B[Gerador Python]
    B --> C[Dados sintéticos]
    C --> D[Validação e banco SQL]
    D --> E[Previsões e avaliação]
    E --> F[Sugestões de reposição]
    E --> G[Conferência no Google Sheets]
    F --> H[Dashboard no Lovable]
    H --> I[Resultados e apresentação no LinkedIn]
```

## 4. Modelagem de dados

| Conjunto | Granularidade e conteúdo previsto |
|---|---|
| Produtos | Um registro por SKU: categoria, unidade, custo, preço e múltiplo de reposição |
| Unidades | Um registro por CD ou filial: código, região e perfil operacional |
| Calendário | Uma linha por dia: mês, semana, dias úteis e eventos simulados |
| Demanda simulada | Quantidade solicitada antes da limitação por estoque, por dia, SKU e filial; referência para diagnóstico |
| Vendas | Quantidade efetivamente atendida por dia, SKU e filial; devoluções identificadas separadamente |
| Estoques | Saldo inicial e final diário por SKU e unidade, com sinalização de ruptura |
| Movimentações | Entradas, saídas, transferências, devoluções e ajustes, com origem e destino |
| Pedidos | Pedidos de compra e transferência, quantidades, status e datas previstas e realizadas |
| Parâmetros | Prazos, ciclos de revisão, múltiplos e regras de sazonalidade |
| Resultados | Previsões por origem e horizonte, erros e sugestões de reposição |

As chaves e regras de relacionamento serão detalhadas no dicionário de dados. A demanda simulada será preservada para avaliar o efeito das rupturas; sua disponibilidade é uma vantagem da simulação que pode não existir em uma operação real.

## 5. Realismo e qualidade da simulação

- Produtos com alto, médio e baixo giro e demanda intermitente.
- Sazonalidade por categoria e diferenças de demanda entre filiais.
- Tendência e variação aleatória com parâmetros documentados.
- Promoções e eventos identificados no calendário.
- Rupturas, devoluções e atrasos de entrega com regras explícitas.
- Semente aleatória fixa e parâmetros versionados para reprodução.
- Vendas limitadas pelo estoque disponível; demanda não atendida registrada separadamente.
- Transferências conciliadas entre saída da origem e entrada no destino, respeitando o tempo em trânsito.
- Validação do balanço: saldo final = saldo inicial + entradas - saídas, considerando ajustes documentados.
- Unidades de medida consistentes por SKU e ausência de estoque negativo não justificado.

Antes dos modelos, será definida a variável prevista: vendas líquidas, demanda solicitada ou uma estimativa ajustada para ruptura. Essa decisão deverá ser registrada e aplicada igualmente aos modelos comparados. **Vendas limitadas por falta de estoque não devem ser tratadas automaticamente como demanda integral.**

## 6. Métodos de previsão

### 6.1 Média móvel de três meses

```text
Previsão do próximo mês = média da demanda dos três meses completos anteriores
```

Calcular por SKU e filial, com calendário mensal contínuo. Diferenciar zero real de dado ausente. A janela nunca incluirá o mês que está sendo previsto.

### 6.2 Sazonal ingênuo

```text
Previsão do mês = demanda do mesmo mês do ano anterior
```

Será uma referência simples para verificar se os métodos mais elaborados acrescentam valor.

### 6.3 Média móvel ajustada à sazonalidade

```text
Demanda dessazonalizada = demanda observada / índice sazonal do mês

Previsão = média móvel da demanda dessazonalizada
           × índice sazonal do mês previsto
```

Inicialmente, os índices serão estimados por categoria, usando apenas o histórico disponível na data de cada previsão e normalização com média anual igual a 1. O método de estimação deverá considerar tendência e ser documentado. Regras para índice zero, histórico insuficiente e produtos novos serão implementadas antes da avaliação.

## 7. Avaliação dos modelos

Reservar os últimos seis meses para teste. Para cada mês de teste, usar somente o histórico anterior para estimar parâmetros e prever o próximo mês, avançando a origem sucessivamente. Não calcular índices sazonais com dados futuros.

| Indicador | Definição e interpretação |
|---|---|
| MAE | Média do valor absoluto de previsão menos realizado; mede erro na unidade do produto |
| WAPE | Soma dos erros absolutos dividida pela soma do realizado; analisar também por grupo |
| Viés percentual | Soma de previsão menos realizado dividida pela soma do realizado; positivo indica superestimação |

Quando a soma do realizado for zero, WAPE e viés percentual serão sinalizados como indefinidos. O MAE deverá ser comparado com cuidado entre produtos de escalas ou unidades diferentes. O MAPE não será a métrica principal por causa da demanda zero.

Comparar por filial, categoria e perfil de giro, além do total. Registrar cenários em que a média móvel simples supera o ajuste sazonal. Qualquer escolha de modelo orientada pelos resultados de teste deverá ser apresentada como exploratória, sem alegar validação independente posterior.

## 8. Regras de reposição

```text
Posição de estoque = saldo disponível + entradas confirmadas - compromissos

Período de proteção = prazo de entrega + intervalo entre revisões

Estoque-alvo = demanda prevista durante o período de proteção
              + estoque de segurança

Necessidade bruta = máximo(0, estoque-alvo - posição de estoque)
```

A necessidade será arredondada ao múltiplo de reposição. Entradas confirmadas deverão ser consideradas conforme sua data prevista, sem contar recebimentos posteriores ao período relevante. O conceito de saldo disponível será definido para evitar descontar reservas duas vezes.

A distribuição da previsão mensal em dias deverá respeitar o calendário e a unidade de tempo dos prazos. O estoque de segurança será parametrizado na primeira versão, com premissas e limites explícitos; não será apresentado como garantia de nível de serviço.

Separar três resultados:

1. Necessidade calculada da filial.
2. Quantidade viável conforme disponibilidade do CD e prioridade definida.
3. Necessidade pendente que exige abastecimento adicional ou revisão do plano.

Se forem avaliados efeitos sobre ruptura e excesso, simular uma política de referência e a proposta sob a mesma demanda e as mesmas condições de fornecimento. Previsão mais precisa, isoladamente, não comprova melhoria operacional.

## 9. Dashboard planejado

| Página | Informações |
|---|---|
| Visão executiva | Demanda, previsão, estoques e necessidades de reposição |
| Demanda e sazonalidade | Histórico versus previsão, índices e comparação de métodos |
| Reposição | Necessidades por filial, restrições do CD e pendências |
| Qualidade da previsão | MAE, WAPE e viés por modelo, filial e categoria |

Filtros previstos: período, filial, categoria, SKU e modelo. O painel deverá informar unidade de medida, data de referência e origem sintética dos dados. Comparações de custo ou estoque em valor usarão critérios documentados.

## 10. Estrutura proposta do repositório

Os caminhos abaixo são planejados; este README é a primeira entrega.

```text
planejamento-demanda-reposicao/
├── README.md
├── .gitignore
├── requirements.txt
├── config/             # Parâmetros da simulação e planejamento
├── data/
│   ├── sample/         # Amostra pequena para demonstração
│   ├── raw/            # Base gerada localmente
│   └── processed/      # Agregações e resultados
├── src/                # Geração, validação e processamento Python
├── sql/                # Estrutura, consultas, previsões e reposição
├── sheets/             # Instruções e fórmulas de conferência
├── dashboard/          # Especificação e documentação do Lovable
├── docs/               # Dicionário, premissas e decisões
├── reports/            # Resultados e imagens para apresentação
└── tests/              # Verificações de regras e integridade
```

O repositório publicará código e amostra pequena. A base completa deverá ser regenerável localmente; a estratégia de armazenamento será definida conforme volume e limites da plataforma.

## 11. Checklist de andamento

**Legenda:** `[x]` concluído; `[ ]` pendente. Marcar como concluído somente após verificar o critério e registrar a evidência. Etapas parcialmente feitas permanecem pendentes, com anotação no histórico.

### Etapa 0 - Definição inicial

- [x] Definir o problema de previsão e reposição para cinco filiais.
- [x] Definir o escopo inicial de 600 SKUs, CD e 36 meses de histórico.
- [x] Definir o fluxo previsto com Python, SQL, Sheets, Lovable e GitHub.
- [x] Criar o primeiro README e o checklist de acompanhamento.
- [ ] Escolher o banco SQL e a arquitetura de acesso do dashboard.
- [ ] Criar o repositório dedicado no GitHub, sem publicar arquivos pessoais de outros projetos.
- [ ] Configurar ambiente, dependências e regras do `.gitignore`.

**Critério de conclusão:** escopo registrado, ambiente reproduzível e repositório dedicado configurado.

### Etapa 1 - Premissas e modelagem

- [ ] Definir datas, categorias, unidades e perfis das cinco filiais.
- [ ] Definir prazos de entrega, múltiplos e regras de abastecimento.
- [ ] Definir a variável de demanda prevista e o tratamento de rupturas e devoluções.
- [ ] Criar diagrama de dados, chaves e dicionário de campos.
- [ ] Registrar os parâmetros de sazonalidade, tendência e aleatoriedade.

**Critério de conclusão:** regras documentadas e tabelas com granularidade e relacionamentos definidos.

### Etapa 2 - Base sintética

- [ ] Implementar gerador Python com semente fixa.
- [ ] Gerar primeiro uma amostra pequena para conferir as regras.
- [ ] Gerar os 600 SKUs, as cinco filiais e o histórico completo.
- [ ] Simular pedidos, recebimentos, transferências e saldos consistentes.
- [ ] Validar chaves, duplicidades, unidades, balanços e registros de ruptura.
- [ ] Documentar execução e resultado das verificações.

**Critério de conclusão:** base reproduzível e consistente com as regras de negócio.

### Etapa 3 - SQL e conferência no Sheets

- [ ] Criar tabelas e rotina de carga no banco escolhido.
- [ ] Consolidar o calendário mensal por SKU e filial.
- [ ] Implementar média móvel de três meses sem usar dados futuros.
- [ ] Implementar sazonal ingênuo e ajuste sazonal.
- [ ] Criar amostra de 10 a 20 SKUs no Google Sheets.
- [ ] Conferir resultados SQL versus Sheets, incluindo zeros e histórico insuficiente.

**Critério de conclusão:** cálculos equivalentes na amostra e execução para todo o catálogo.

### Etapa 4 - Testes de previsão

- [ ] Implementar as seis origens mensais de teste.
- [ ] Calcular MAE, WAPE e viés com tratamento de denominador zero.
- [ ] Comparar modelos por filial, categoria e giro.
- [ ] Registrar limitações e casos de desempenho inferior.

**Critério de conclusão:** comparação reproduzível e sem vazamento de dados futuros.

### Etapa 5 - Reposição de estoques

- [ ] Definir conversão de previsão mensal para o período de proteção.
- [ ] Implementar posição de estoque e estoque-alvo.
- [ ] Documentar e parametrizar o estoque de segurança.
- [ ] Aplicar múltiplos e restrição de disponibilidade do CD.
- [ ] Definir prioridade de atendimento em caso de escassez.
- [ ] Conferir cenários de estoque zero, excesso, atraso e CD insuficiente.
- [ ] Comparar políticas em simulação, caso sejam divulgados efeitos operacionais.

**Critério de conclusão:** sugestões explicáveis e compatíveis com saldos, prazos e restrições.

### Etapa 6 - Dashboard no Lovable

- [ ] Criar especificação das páginas, filtros e indicadores.
- [ ] Definir e implementar o acesso aos dados sem expor credenciais.
- [ ] Construir as quatro páginas planejadas.
- [ ] Conferir totais e filtros com as saídas SQL.
- [ ] Exibir premissas, datas, unidades e identificação de dados sintéticos.
- [ ] Revisar navegação e visualização em computador e celular.

**Critério de conclusão:** painel funcional e indicadores conciliados com a base.

### Etapa 7 - Publicação do portfólio

- [ ] Atualizar este README com instruções reais de instalação e execução.
- [ ] Publicar código, documentação e amostra no GitHub.
- [ ] Registrar versões das dependências e comandos de reprodução.
- [ ] Revisar dados pessoais, segredos, licença e permissões de uso.
- [ ] Produzir imagens e síntese dos resultados e limitações.
- [ ] Redigir a publicação para o LinkedIn.
- [ ] Revisar e publicar a apresentação do projeto.

**Critério de conclusão:** outra pessoa consegue reproduzir o exemplo e compreender os resultados.

## 12. Histórico de acompanhamento

Registrar uma linha ao concluir cada sessão. Preferir evidências concretas, como caminho de arquivo, consulta, relatório ou commit.

| Sessão | Entrega ou atividade | Evidência | Pendência / próximo passo |
|---|---|---|---|
| Inicial | Definição do escopo e criação do README | Este documento | Escolher banco SQL e detalhar premissas de geração |

### Modelo para novas atualizações

```text
Data:
Etapa:
Atividade realizada:
Arquivo, consulta ou commit:
Verificação executada e resultado:
Dificuldade ou decisão:
Próximo passo:
```

## 13. Próxima entrega

**Detalhar o dicionário de dados e os parâmetros da simulação.** Em seguida, implementar um gerador com poucos SKUs e conferir os fluxos antes de expandir para os 600 produtos.

Ainda não existem scripts, banco, planilha ou dashboard entregues neste projeto. As instruções executáveis serão adicionadas à medida que essas etapas forem implementadas.
