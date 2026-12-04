--Trabalho 04 - Trigger e Log
--Banco: Player One (biblioteca de jogos)

--Tabela principal do trabalho 01: jogos (cadastro principal do banco, todas as outras tabelas giram em volta dela).


--limpa o que já existir pra poder rodar mais de uma vez
DROP TRIGGER IF EXISTS trg_log_jogos ON jogos;
DROP FUNCTION IF EXISTS fn_log_jogos();
DROP TABLE IF EXISTS log_jogos;


--tabela de log
CREATE TABLE log_jogos (
    id_log SERIAL PRIMARY KEY,
    operacao VARCHAR(10) NOT NULL,
    id_jogo INTEGER NOT NULL,
    titulo VARCHAR(100) NOT NULL,
    preco_antigo NUMERIC(10,2),
    preco_novo NUMERIC(10,2),
    usuario VARCHAR(50) NOT NULL DEFAULT CURRENT_USER,
    data_hora TIMESTAMP NOT NULL DEFAULT NOW(),
    CONSTRAINT ck_log_operacao CHECK (operacao IN ('INSERT', 'UPDATE', 'DELETE'))
);


--function do trigger
CREATE OR REPLACE FUNCTION fn_log_jogos()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_jogos (operacao, id_jogo, titulo, preco_antigo, preco_novo)
        VALUES ('INSERT', NEW.id_jogo, NEW.titulo, NULL, NEW.preco);
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO log_jogos (operacao, id_jogo, titulo, preco_antigo, preco_novo)
        VALUES ('UPDATE', NEW.id_jogo, NEW.titulo, OLD.preco, NEW.preco);
        RETURN NEW;

    ELSE
        INSERT INTO log_jogos (operacao, id_jogo, titulo, preco_antigo, preco_novo)
        VALUES ('DELETE', OLD.id_jogo, OLD.titulo, OLD.preco, NULL);
        RETURN OLD;
    END IF;
END;
$$ LANGUAGE plpgsql;


--trigger: AFTER porque só quero registrar depois que o comando deu certo,
--FOR EACH ROW pra gerar uma linha de log pra cada jogo afetado
CREATE TRIGGER trg_log_jogos
AFTER INSERT OR UPDATE OR DELETE ON jogos
FOR EACH ROW
EXECUTE FUNCTION fn_log_jogos();


--TESTES
--1) INSERT: cadastra um jogo novo

INSERT INTO jogos (titulo, id_desenvolvedora, id_genero, ano_lancamento, classificacao_indicativa, modo_jogo, preco)
VALUES ('Portal 2', 1, 7, 2011, 12, 'AMBOS', 36.90);

--2) UPDATE: muda o preço do jogo novo e de um jogo que já existia
UPDATE jogos SET preco = 29.90 WHERE titulo = 'Portal 2';
UPDATE jogos SET preco = 89.90 WHERE titulo = 'Minecraft';

--volta o Minecraft pro preço original (isso também entra no log)
UPDATE jogos SET preco = 99.90 WHERE titulo = 'Minecraft';

--3) DELETE: apaga o jogo de teste (não dá pra apagar jogo que já está na biblioteca de alguém por causa da chave estrangeira, por isso o teste é com o Portal 2)
DELETE FROM jogos WHERE titulo = 'Portal 2';

--olhando o log
SELECT * FROM log_jogos ORDER BY id_log;

--só as mudanças de preço, mostrando de quanto pra quanto
SELECT titulo, operacao, preco_antigo, preco_novo, data_hora
FROM log_jogos
WHERE operacao = 'UPDATE'
ORDER BY data_hora;