-- Executar no DBeaver após conectar ao projeto PostgreSQL/Supabase.
-- Verificação somente leitura: não cria tabelas nem altera dados.
SELECT current_database() AS banco,
       current_user AS usuario,
       version() AS versao_postgresql;
