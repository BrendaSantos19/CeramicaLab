-- Ceramica Lab | Bloco B | Aplicar uma vez, validando tambem os registos existentes.
-- Executar como lote independente. Em caso de conflito, nada e confirmado.
IF DB_NAME() <> N'ceramica_lab' OR @@TRANCOUNT <> 0
    THROW 51000, 'Verifique a base de dados e termine transacoes abertas.', 1;

SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;

    ALTER TABLE dbo.submissao_etapa
        ADD CONSTRAINT UQ_SubmissaoEtapa_Tipo UNIQUE (submissao_id, tipo_etapa);

    ALTER TABLE dbo.utilizador_submissao WITH CHECK
        ADD CONSTRAINT CK_B_utilizador_submissao_Conclusao CHECK (percentagem_conclusao BETWEEN 0 AND 100);

    ALTER TABLE dbo.utilizador WITH CHECK
        ADD CONSTRAINT CK_B_utilizador_Total CHECK (pontuacao_total >= 0);

    ALTER TABLE dbo.submissao_etapa WITH CHECK
        ADD CONSTRAINT CK_B_submissao_etapa_Pontos CHECK (pontos >= 0);

    ALTER TABLE dbo.utilizador_submissao WITH CHECK
        ADD CONSTRAINT CK_B_utilizador_submissao_Final CHECK (pontuacao_final >= 0);

    ALTER TABLE dbo.modelo WITH CHECK
        ADD CONSTRAINT CK_B_modelo_Maximo CHECK (pontuacao_maxima > 0);

    ALTER TABLE dbo.medalha WITH CHECK
        ADD CONSTRAINT CK_B_medalha_Pontos CHECK (score_necessario >= 0);

    ALTER TABLE dbo.nivel WITH CHECK
        ADD CONSTRAINT CK_B_nivel_Minimo CHECK (pontuacao_minima >= 0);

    ALTER TABLE dbo.nivel WITH CHECK
        ADD CONSTRAINT CK_B_nivel_Intervalo CHECK (pontuacao_maxima IS NULL OR pontuacao_maxima >= pontuacao_minima);

    ALTER TABLE dbo.produto WITH CHECK
        ADD CONSTRAINT CK_B_produto_Envio CHECK (custo_envio >= 0);

    ALTER TABLE dbo.produto WITH CHECK
        ADD CONSTRAINT CK_B_produto_Materiais CHECK (custo_materiais >= 0);

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
