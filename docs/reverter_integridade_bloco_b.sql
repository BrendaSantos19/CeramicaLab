-- Ceramica Lab | Bloco B | Reverter apenas as 11 restricoes desta versao.
-- Executar como lote independente. Em caso de conflito, nada e confirmado.
IF DB_NAME() <> N'ceramica_lab' OR @@TRANCOUNT <> 0
    THROW 51000, 'Verifique a base de dados e termine transacoes abertas.', 1;

SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;

    ALTER TABLE dbo.produto DROP CONSTRAINT CK_B_produto_Materiais;
    ALTER TABLE dbo.produto DROP CONSTRAINT CK_B_produto_Envio;
    ALTER TABLE dbo.nivel DROP CONSTRAINT CK_B_nivel_Intervalo;
    ALTER TABLE dbo.nivel DROP CONSTRAINT CK_B_nivel_Minimo;
    ALTER TABLE dbo.medalha DROP CONSTRAINT CK_B_medalha_Pontos;
    ALTER TABLE dbo.modelo DROP CONSTRAINT CK_B_modelo_Maximo;
    ALTER TABLE dbo.utilizador_submissao DROP CONSTRAINT CK_B_utilizador_submissao_Final;
    ALTER TABLE dbo.submissao_etapa DROP CONSTRAINT CK_B_submissao_etapa_Pontos;
    ALTER TABLE dbo.utilizador DROP CONSTRAINT CK_B_utilizador_Total;
    ALTER TABLE dbo.utilizador_submissao DROP CONSTRAINT CK_B_utilizador_submissao_Conclusao;
    ALTER TABLE dbo.submissao_etapa DROP CONSTRAINT UQ_SubmissaoEtapa_Tipo;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
