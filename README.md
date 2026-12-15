# Planejamento de Demanda e Reposição de Estoques

Projeto de portfólio de **Supply Chain e análise de dados**, com previsão de demanda por média móvel e sazonalidade e sugestão de reposição para cinco filiais.

**Autor:** Diego Felipe Gonçalves Mendonça

**Status:** etapa 1 concluída como especificação; conexão com o banco e implementação SQL ainda pendentes.

**Repositório:** [planejamento-demanda-e-repo-estoque-01](https://github.com/DiegoMendonc/planejamento-demanda-e-repo-estoque-01)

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
| Catálogo | 600 SKUs em oito categorias; 120 de alto giro, 180 de médio, 180 de baixo e 120 intermitentes |
| Histórico | 01/01/2023 a 31/12/2025: 36 meses completos, 1.096 dias |
| Previsão | Mensal, por SKU e filial |
| Reposição | Revisão semanal das necessidades das filiais |
| Abastecimento | Transferências do CD para as filiais; entradas de fornecedores no CD |
| Modelos | Média móvel de três meses, sazonal ingênuo e média móvel ajustada à sazonalidade |
| Avaliação | Julho a dezembro de 2025, com seis previsões sucessivas de um mês |
| Visualização | Dashboard no Lovable |

As datas, categorias, perfis de filiais e regras de geração estão definidos nas [premissas da simulação](documentacao/premissas_simulacao.md). O [dicionário de dados](documentacao/dicionario_dados.md) especifica campos, tipos, chaves e relacionamentos. Os CSVs em `configuracoes/` registram categorias, unidades e perfis de giro.

Serão 3.288.000 linhas de demanda diária (600 SKUs × 5 filiais × 1.096 dias), inclusive zeros, e 3.945.600 linhas de estoque diário considerando também o CD. Isso não inclui pedidos e movimentos. O primeiro piloto usará 20 SKUs de todas as categorias e perfis, cinco filiais e o CD, de janeiro a março de 2023. A geração completa depende da medição de capacidade do banco.

### Fora da primeira versão

- Integração com ERP real e atualização operacional em tempo real.
- Otimização de rotas, fretes e capacidade física dos veículos.
- Modelos avançados de machine learning.
- Execução automática de pedidos de compra ou transferências.
- Comprovação de economia financeira real.

## 3. Ferramentas e responsabilidades

| Ferramenta | Uso planejado |
|---|---|
| PostgreSQL no Supabase | Gerar os dados sintéticos, validar a base e calcular previsões, indicadores e sugestões de reposição em SQL |
| DBeaver | Conectar ao PostgreSQL, executar consultas e conferir resultados |
| Google Sheets | Conferir uma amostra de 10 a 20 SKUs e explicar as fórmulas |
| Lovable | Construir a interface de exploração dos resultados |
| GitHub | Versionar código, documentação e evidências do projeto |

**Banco escolhido: PostgreSQL no Supabase, acessado pelo DBeaver.** O DBeaver é o cliente SQL; o PostgreSQL é o SGBD. Geração, validação e processamento dos dados serão feitos com scripts SQL executados pelo DBeaver. O dashboard Lovable consumirá resultados agregados pela API HTTPS do Supabase, com permissões de leitura e RLS. O DBeaver acessará o PostgreSQL por conexão com SSL. A arquitetura está definida; o projeto Supabase e as conexões ainda não foram provisionados ou testados.

O Google Sheets receberá uma amostra e resultados agregados, evitando carregar toda a base diária. Credenciais e arquivos com segredos não deverão ser publicados. Consulte [a arquitetura e o guia do DBeaver](documentacao/arquitetura.md), com referências oficiais e passos de conexão.

### Ambiente local

Requer DBeaver com driver PostgreSQL, acesso a um projeto Supabase e Git para versionamento. Google Sheets será usado para conferência e Lovable para apresentação. **Este projeto não utiliza Python nem requer ambiente virtual ou instalação de pacotes.**

1. Criar ou selecionar o projeto Supabase.
2. Configurar a conexão PostgreSQL no DBeaver com SSL e certificado, conforme o [guia de arquitetura](documentacao/arquitetura.md).
3. Executar `consultas_sql/00_verificar_conexao.sql` no editor SQL do DBeaver.
4. Após a modelagem, executar os scripts numerados de criação, geração, validação e cálculo na ordem documentada.

Por enquanto, somente o script de verificação de conexão foi entregue. O banco e o driver ainda não foram validados. O DBeaver não lê `.env` automaticamente; `.env.example` serve apenas como referência opcional dos campos de conexão. Credenciais devem permanecer locais.

### Versionamento e isolamento

Esta pasta possui seu próprio `.git`, ligado ao repositório informado, na branch local `codex/etapa-0`. Execute os comandos Git dentro dela. Currículos e arquivos de outros projetos ficam fora da raiz deste repositório.

O `.gitignore` exclui `.env`, certificados, configurações locais do DBeaver, caches e bases completas. A amostra em `dados/amostras` poderá ser publicada após revisão. Arquivos locais de ferramentas anteriormente utilizadas também permanecem ignorados para evitar publicação acidental.

**Verificações realizadas:** vínculo do repositório remoto confirmado e exclusões de arquivos locais conferidas com `git check-ignore`. A lista de arquivos candidatos ao versionamento contém apenas este projeto. Conexão ao banco, geração de dados e cálculos SQL ainda não foram testados. Os testes anteriores de um ambiente Python foram descontinuados com a alteração do escopo e não validam o fluxo atual.

### Fluxo planejado

```mermaid
flowchart LR
    A[Premissas e parâmetros] --> B[Scripts SQL pelo DBeaver]
    B --> C[Dados sintéticos no PostgreSQL Supabase]
    C --> D[Validação em SQL]
    D --> E[Previsões e avaliação]
    E --> F[Sugestões de reposição]
    E --> G[Conferência no Google Sheets]
    F --> K[Resultados agregados e API Supabase]
    K --> H[Dashboard no Lovable]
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

As chaves e regras de relacionamento estão detalhadas no [dicionário de dados](documentacao/dicionario_dados.md), com diagrama e 16 tabelas planejadas: controle da execução, cadastros, operações e resultados. Os dados detalhados ficarão no schema privado `simulacao`; a camada pública do dashboard será definida na etapa 6. A demanda simulada será preservada para avaliar o efeito das rupturas; sua disponibilidade é uma vantagem da simulação que pode não existir em uma operação real.

## 5. Realismo e qualidade da simulação

- Produtos com alto, médio e baixo giro e demanda intermitente.
- Sazonalidade por categoria e diferenças de demanda entre filiais.
- Tendência e variação aleatória com parâmetros documentados.
- Promoções e eventos identificados no calendário.
- Rupturas, devoluções e atrasos de entrega com regras explícitas.
- Parâmetros versionados e geração SQL determinística por chaves, datas e semente documentada. A estratégia será implementada e validada na etapa 2; não depender da ordem incidental de execução de funções aleatórias.
- Vendas limitadas pelo estoque disponível; demanda não atendida registrada separadamente.
- Transferências conciliadas entre saída da origem e entrada no destino, respeitando o tempo em trânsito.
- Validação do balanço: saldo final = saldo inicial + entradas - saídas, considerando ajustes documentados.
- Unidades de medida consistentes por SKU e ausência de estoque negativo não justificado.

**Variável prevista definida: demanda solicitada mensal por SKU e filial**, antes da limitação por estoque. A mesma variável será usada pelos três modelos, com histórico anterior à origem. Vendas atendidas, perdas por ruptura e devoluções serão medidas separadamente. Essa informação completa é conhecida por construção e não deve ser apresentada como disponível em qualquer empresa real.

As filiais operam de segunda a sábado, exceto 1º de janeiro e 25 de dezembro no calendário didático. Prazos-base de transferência variam de 1 a 4 dias corridos; fornecedor virtual entrega ao CD em 14 dias. Revisão semanal, atrasos, promoções, devoluções e regras de alocação estão especificados nas premissas. Os valores são hipóteses do projeto, não estatísticas do setor.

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

Os índices serão estimados por categoria usando anos completos anteriores à origem: taxa por dia aberto de cada mês dividida pela taxa diária do respectivo ano, média por mês e normalização dos doze índices para média 1. O ajuste sazonal usará taxas por dia aberto para separar efeito de calendário. As regras de histórico insuficiente e índice neutro estão nas premissas. O índice verdadeiro do gerador não será fornecido aos modelos.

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

O README, as configurações Git, o guia de arquitetura, as premissas, o dicionário, três CSVs de parâmetros e a consulta de conexão já existem. A geração e os cálculos de negócio ainda não foram implementados.

```text
planejamento-demanda-e-repo-estoque-01/
├── README.md
├── .gitignore
├── .gitattributes
├── .env.example
├── configuracoes/      # categorias.csv, unidades.csv e perfis_giro.csv
├── dados/
│   ├── amostras/       # Base pequena para demonstração e conferência
│   ├── brutos/         # Exportações dos dados simulados, antes de agregações
│   └── processados/    # Exportações das agregações e resultados
├── consultas_sql/     # Comandos para criar, gerar e analisar os dados no banco
├── planilhas/         # Instruções e fórmulas de conferência no Google Sheets
├── painel/            # Especificação e documentação do dashboard no Lovable
├── documentacao/      # Dicionário de dados, premissas e decisões
├── relatorios/        # Resultados e imagens para apresentação
└── validacoes/        # Consultas SQL para conferir regras e integridade
```

O repositório publicará scripts SQL e amostra pequena. A base completa deverá ser regenerável no PostgreSQL; a estratégia de armazenamento será definida conforme volume e limites da plataforma. Fazer uma carga piloto antes de gerar o histórico completo, pois geração e armazenamento consumirão recursos do banco Supabase.

Os nomes das pastas estão em português, sem espaços ou acentos, para facilitar seu uso nos caminhos e comandos. `consultas_sql` contém os arquivos de instruções executados no DBeaver; os dados ficam armazenados no PostgreSQL. A pasta `dados` será usada para amostras e exportações, quando necessárias.

`README.md`, `.gitignore`, `.gitattributes`, `.env.example` e `.gitkeep` mantêm seus nomes técnicos para funcionar com as ferramentas. `.git` guarda o histórico do repositório. A pasta local `.venv`, remanescente da configuração anterior e ignorada pelo Git, não participa deste projeto em SQL.

## 11. Checklist de andamento

**Legenda:** `[x]` concluído; `[ ]` pendente. Marcar como concluído somente após verificar o critério e registrar a evidência. Etapas parcialmente feitas permanecem pendentes, com anotação no histórico.

### Etapa 0 - Definição inicial

- [x] Definir o problema de previsão e reposição para cinco filiais.
- [x] Definir o escopo inicial de 600 SKUs, CD e 36 meses de histórico.
- [x] Definir o fluxo previsto com PostgreSQL, DBeaver, Sheets, Lovable e GitHub, sem Python.
- [x] Criar o primeiro README e o checklist de acompanhamento.
- [x] Escolher o banco SQL e a arquitetura de acesso do dashboard: PostgreSQL/Supabase, DBeaver e API HTTPS com leitura controlada.
- [x] Criar o repositório dedicado no GitHub, sem publicar arquivos pessoais de outros projetos: remoto confirmado e cópia local isolada vinculada.
- [x] Preparar estrutura SQL, regras do `.gitignore`, documentação de conexão e referência de credenciais locais.
- [ ] Validar os pré-requisitos operacionais: DBeaver, driver PostgreSQL e conexão Supabase.

**Critério de conclusão:** escopo registrado, repositório dedicado configurado e pré-requisitos operacionais validados. Documentação e estrutura local estão prontas; a etapa 0 permanece parcialmente concluída até validar o acesso pelo DBeaver.

**Pendências de ativação e publicação:**

- [ ] Criar ou selecionar o projeto Supabase e informar credenciais locais.
- [ ] Configurar o DBeaver e validar a conexão PostgreSQL com SSL.
- [ ] Executar `consultas_sql/00_verificar_conexao.sql` no DBeaver com sucesso.
- [ ] Publicar os arquivos desta configuração no GitHub; alterações preparadas apenas localmente.

### Etapa 1 - Premissas e modelagem

- [x] Definir datas, categorias, unidades e perfis das cinco filiais: premissas e CSVs em `configuracoes/`.
- [x] Definir prazos de entrega, múltiplos e regras de abastecimento: seções 2, 6 e 7 das premissas.
- [x] Definir a variável de demanda prevista e o tratamento de rupturas e devoluções: seção 5 das premissas.
- [x] Criar diagrama de dados, chaves e dicionário de campos: `documentacao/dicionario_dados.md`.
- [x] Registrar os parâmetros de sazonalidade, tendência e aleatoriedade: CSVs e seções 3 e 4 das premissas.

**Critério de conclusão:** regras documentadas e tabelas com granularidade e relacionamentos definidos. Concluído como especificação; não significa tabelas criadas, dados gerados ou consultas executadas no banco.

### Etapa 2 - Base sintética

- [ ] Implementar gerador em SQL com parâmetros e estratégia determinística documentados.
- [ ] Gerar primeiro o piloto de 20 SKUs e cinco filiais, de janeiro a março de 2023, para conferir as regras e medir capacidade.
- [ ] Gerar os 600 SKUs, as cinco filiais e o histórico completo.
- [ ] Simular pedidos, recebimentos, transferências e saldos consistentes.
- [ ] Validar chaves, duplicidades, unidades, balanços e registros de ruptura.
- [ ] Documentar execução e resultado das verificações.

**Critério de conclusão:** base reproduzível e consistente com as regras de negócio.

### Etapa 3 - SQL e conferência no Sheets

- [ ] Consolidar e revisar a estrutura e a rotina de geração/carga criadas para o piloto da etapa 2.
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
- [ ] Registrar versões de PostgreSQL e DBeaver, configurações e ordem dos scripts SQL para reprodução.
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
| Etapa 0 - configuração inicial | PostgreSQL/Supabase e DBeaver definidos; remoto confirmado; configuração inicial com Python, posteriormente descontinuada | Histórico local; configuração substituída pelo escopo SQL abaixo | Não utilizar o ambiente anterior neste projeto |
| Etapa 0 - revisão de escopo | Python retirado; geração, validação e processamento transferidos para SQL pelo DBeaver; checklist ajustado | Este README, `documentacao/arquitetura.md`, `.gitignore`, `consultas_sql/00_verificar_conexao.sql` | Validar conexão Supabase/DBeaver e detalhar o dicionário de dados |
| Organização das pastas | Pastas renomeadas em português; caminhos internos e regras de exclusão atualizados | Estrutura desta seção e `.gitignore` | Seguir com a conexão e a modelagem de dados |
| Etapa 1 - premissas e modelagem | Calendário, catálogo, giro, demanda, abastecimento e modelo lógico definidos; contagens dos CSVs conferidas | `documentacao/premissas_simulacao.md`, `documentacao/dicionario_dados.md`, `configuracoes/` | Validar conexão e implementar estrutura SQL e piloto da etapa 2 |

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

**Validar a conexão no DBeaver e implementar a etapa 2: estrutura SQL e geração do piloto de 20 SKUs.** Usar o dicionário e os parâmetros já definidos, validar a reprodução e o balanço de estoque e medir o banco antes de expandir para os 600 produtos.

Foi entregue o script SQL de verificação de conexão. Geração de dados, tabelas de negócio, validações, previsão e reposição serão implementadas em SQL nas próximas etapas. A planilha e o dashboard também permanecem pendentes. As conexões externas ainda dependem da ativação descrita acima.
