# Arquitetura e preparação do banco

## Decisão da etapa 0

- **SGBD:** PostgreSQL, hospedado em um projeto Supabase próprio.
- **Cliente SQL:** DBeaver, com driver PostgreSQL.
- **Geração e processamento:** scripts PostgreSQL versionados, executados pelo DBeaver. Python foi retirado do escopo.
- **Dashboard:** Lovable conectado ao Supabase pela API HTTPS; o navegador não recebe a senha PostgreSQL.
- **Repositório:** https://github.com/DiegoMendonc/planejamento-demanda-e-repo-estoque-01

DBeaver é a ferramenta para conectar, executar SQL e inspecionar resultados. O servidor PostgreSQL armazena e processa os dados. A escolha do Supabase facilita o acesso do dashboard hospedado, sem expor um banco instalado no computador.

## Camadas previstas

```mermaid
flowchart LR
    A[Scripts SQL: geração, validação e cálculos] --> C[DBeaver: execução e conferência]
    C -->|PostgreSQL com SSL| B[PostgreSQL no Supabase]
    B --> D[Resultados agregados de previsão e reposição]
    D --> E[Data API do Supabase com permissões de leitura]
    E -->|HTTPS| F[Dashboard Lovable]
```

As tabelas detalhadas ficarão em schema não exposto pela API. A camada do dashboard usará tabelas de resultados agregados, com RLS e políticas de leitura explícitas. Escrita pelo navegador ficará bloqueada. Preferir tabelas com RLS; views exigem revisão específica de permissões e comportamento de segurança.

O primeiro painel poderá ler resultados sintéticos públicos com a chave publicável e as permissões limitadas. A publicação depende de conferir essas políticas. Chave publicável não substitui RLS; senha PostgreSQL, chave secreta e service_role nunca irão ao frontend. A conexão e as políticas serão implementadas na etapa do dashboard.

O histórico será gerado no PostgreSQL por scripts executados pelo DBeaver. Antes da geração integral, medir o tamanho real e a capacidade do projeto Supabase. Limites e custos dependem do plano; priorizar piloto e agregações, sem presumir que milhões de linhas cabem no plano escolhido. A etapa 1 definiu [premissas](premissas_simulacao.md) e [dicionário de dados](dicionario_dados.md), ainda sem criar tabelas.

## Conectar pelo DBeaver

1. Criar ou selecionar um projeto Supabase próprio. Essa ação ainda está pendente e não foi executada por esta configuração local.
2. No painel **Connect**, copiar os campos da conexão PostgreSQL. Se a rede não suportar a conexão direta IPv6, selecionar **Session pooler** e usar exatamente host, porta e usuário fornecidos. Não misturar campos de modos diferentes.
3. Baixar o certificado CA do projeto e guardá-lo fora do repositório, por exemplo em uma pasta local de certificados.
4. No DBeaver, criar uma conexão **PostgreSQL** e preencher host, porta, database, usuário e senha. Permitir o download do driver se solicitado.
5. Na configuração SSL, usar validação completa (`verify-full`) e informar o certificado CA. Não desabilitar a validação para contornar erros de conexão.
6. Clicar em **Test Connection**. Se funcionar, executar `consultas_sql/00_verificar_conexao.sql`. O script faz somente leitura.
7. Se desejar manter uma referência local, copiar `.env.example` para `.env` e preencher os campos localmente. O DBeaver não importa esse arquivo; seu uso é opcional e não há aplicação lendo suas variáveis nesta etapa.
8. Registrar o resultado de `consultas_sql/00_verificar_conexao.sql` no histórico do README, sem publicar usuário, senha ou detalhes sensíveis da conexão.

Não é necessário criar tabelas de negócio nesta etapa. Modelagem e carga serão feitas após o dicionário de dados.

## Estado da implementação

- Decisão arquitetural, estrutura SQL e regras Git documentadas; nenhum runtime Python é necessário.
- Banco, credenciais, driver e conexão do DBeaver ainda não verificados.
- Integração Lovable, tabelas de resultados e políticas RLS ainda não implementadas.

## Fontes oficiais

- [PostgreSQL no DBeaver](https://dbeaver.com/docs/dbeaver/Database-driver-PostgreSQL/)
- [Conexões PostgreSQL no Supabase](https://supabase.com/docs/guides/database/connecting-to-postgres)
- [Supabase e DBeaver](https://supabase.com/docs/guides/database/dbeaver)
- [Supabase no Lovable](https://docs.lovable.dev/integrations/supabase)
- [Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security)
