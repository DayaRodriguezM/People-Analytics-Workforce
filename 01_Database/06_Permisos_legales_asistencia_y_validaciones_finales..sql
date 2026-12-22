USE PeopleAnalytics;
GO

SELECT
    TA.ID_Tipo_Absentismo,
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo,
    COUNT(A.ID_Absentismo) AS Total_Eventos,
    SUM(A.Dias_Corridos) AS Total_Dias_Corridos,
    SUM(A.Dias_Habiles) AS Total_Dias_Habiles,
    SUM(A.Horas_Absentismo) AS Total_Horas
FROM dbo.Tipos_Absentismo AS TA
LEFT JOIN dbo.Absentismos AS A
    ON TA.ID_Tipo_Absentismo = A.ID_Tipo_Absentismo
GROUP BY
    TA.ID_Tipo_Absentismo,
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo
ORDER BY TA.ID_Tipo_Absentismo;

SELECT
    CASE
        WHEN OBJECT_ID(
            'tempdb..#Jornadas_Disponibles_Absentismos'
        ) IS NOT NULL
        THEN 'Tabla temporal disponible'
        ELSE 'Debemos reconstruir la tabla temporal'
    END AS Estado;

-- Reconstrucción de la tabla temporal
-- Recuperación de jornadas disponibles

DROP TABLE IF EXISTS #Jornadas_Disponibles_Absentismos;

SELECT
    TP.ID_Turno,
    TP.ID_Contrato,
    C.ID_Colaborador,
    TP.ID_Historial,
    TP.ID_Patron,
    TP.Fecha,
    TP.Horas_Programadas
INTO #Jornadas_Disponibles_Absentismos
FROM dbo.Turnos_Programados AS TP
INNER JOIN dbo.Contratos AS C
    ON TP.ID_Contrato = C.ID_Contrato
WHERE TP.Horas_Programadas > 0
    AND TP.Es_Descanso = 0
    AND TP.Es_Feriado_No_Trabajado = 0
    AND NOT EXISTS (
        SELECT 1
        FROM dbo.Absentismos AS A
        INNER JOIN dbo.Contratos AS CA
            ON A.ID_Contrato = CA.ID_Contrato
        WHERE CA.ID_Colaborador = C.ID_Colaborador
            AND TP.Fecha BETWEEN A.Fecha_Inicio
                             AND A.Fecha_Fin
    );

-- Validación de la reconstrucción
SELECT
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles
FROM #Jornadas_Disponibles_Absentismos;

-- Comparación de resultados
-- Conciliación de jornadas disponibles
SELECT
    YEAR(TP.Fecha) AS Anio,
    COUNT(*) AS Jornadas_Originales,
    COUNT(JD.ID_Turno) AS Jornadas_Disponibles,
    COUNT(*) - COUNT(JD.ID_Turno) AS Jornadas_Excluidas,
    SUM(TP.Horas_Programadas) AS Horas_Originales,
    SUM(ISNULL(JD.Horas_Programadas, 0)) AS Horas_Disponibles,
    SUM(TP.Horas_Programadas)
        - SUM(ISNULL(JD.Horas_Programadas, 0)) AS Horas_Excluidas
FROM dbo.Turnos_Programados AS TP
LEFT JOIN #Jornadas_Disponibles_Absentismos AS JD
    ON TP.ID_Turno = JD.ID_Turno
WHERE TP.Horas_Programadas > 0
    AND TP.Es_Descanso = 0
    AND TP.Es_Feriado_No_Trabajado = 0
GROUP BY YEAR(TP.Fecha)
ORDER BY Anio;

-- Validación de la fecha de corte
SELECT
    COUNT(*) AS Jornadas_Originales,
    SUM(TP.Horas_Programadas) AS Horas_Originales,
    COUNT(JD.ID_Turno) AS Jornadas_Disponibles,
    SUM(JD.Horas_Programadas) AS Horas_Disponibles
FROM dbo.Turnos_Programados AS TP
LEFT JOIN #Jornadas_Disponibles_Absentismos AS JD
    ON TP.ID_Turno = JD.ID_Turno
WHERE TP.Fecha BETWEEN '20261217' AND '20261231'
    AND TP.Horas_Programadas > 0
    AND TP.Es_Descanso = 0
    AND TP.Es_Feriado_No_Trabajado = 0;

-- Creación del catálogo de permisos legales
CREATE TABLE dbo.Tipos_Permiso_Legal (
    ID_Tipo_Permiso_Legal INT IDENTITY(1,1) PRIMARY KEY,
    Codigo_Permiso VARCHAR(20) NOT NULL UNIQUE,
    Nombre_Permiso NVARCHAR(100) NOT NULL,
    Dias_Permiso INT NOT NULL CHECK (Dias_Permiso > 0),
    Base_Calculo NVARCHAR(40) NOT NULL,
    Referencia_Legal NVARCHAR(100) NOT NULL,
    Estado BIT NOT NULL DEFAULT 1,

    CHECK (Base_Calculo IN (
        N'Días corridos',
        N'Días hábiles',
        N'Días hábiles LV',
        N'Días hábiles LS',
        N'Según jornada'
    ))
);

-- Carga del catálogo
INSERT INTO dbo.Tipos_Permiso_Legal (
    Codigo_Permiso,
    Nombre_Permiso,
    Dias_Permiso,
    Base_Calculo,
    Referencia_Legal
)
VALUES
('FHI', N'Fallecimiento de hijo',
    10, N'Días corridos', N'Artículo 66'),

('FG', N'Fallecimiento gestacional',
    7, N'Días hábiles', N'Artículo 66'),

('FCC', N'Fallecimiento de cónyuge o conviviente civil',
    7, N'Días corridos', N'Artículo 66'),

('FPH', N'Fallecimiento de padre, madre o hermano',
    4, N'Días hábiles LS', N'Artículo 66'),

('MAT', N'Matrimonio o unión civil',
    5, N'Días hábiles LV', N'Artículo 207 bis'),

('NAC', N'Permiso paternal por nacimiento de hijo',
    5, N'Según jornada', N'Artículo 195');

-- Validación del catálogo
SELECT *
FROM dbo.Tipos_Permiso_Legal
ORDER BY ID_Tipo_Permiso_Legal;

-- Incorporación de la nueva columna
ALTER TABLE dbo.Absentismos
ADD ID_Tipo_Permiso_Legal INT NULL;

-- Creación de la clave foránea
ALTER TABLE dbo.Absentismos
WITH CHECK ADD CONSTRAINT FK_Absentismos_Tipo_Permiso_Legal
FOREIGN KEY (ID_Tipo_Permiso_Legal)
REFERENCES dbo.Tipos_Permiso_Legal (ID_Tipo_Permiso_Legal);

-- Restricción de coherencia
ALTER TABLE dbo.Absentismos
WITH CHECK ADD CONSTRAINT CK_Absentismos_Permiso_Legal
CHECK (
    (ID_Tipo_Absentismo = 7
        AND ID_Tipo_Permiso_Legal IS NOT NULL)
    OR
    (ID_Tipo_Absentismo <> 7
        AND ID_Tipo_Permiso_Legal IS NULL)
);

-- Validación de la estructura
EXEC sp_help 'dbo.Absentismos';

-- Validación de registros existentes

SELECT
    COUNT(*) AS Total_Absentismos,
    COUNT(ID_Tipo_Permiso_Legal) AS Permisos_Legales
FROM dbo.Absentismos;

-- Validación del universo disponible
SELECT
    YEAR(Fecha) AS Anio,
    COUNT(DISTINCT ID_Colaborador) AS Colaboradores_Disponibles,
    COUNT(DISTINCT ID_Contrato) AS Contratos_Disponibles,
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles
FROM #Jornadas_Disponibles_Absentismos
WHERE Fecha BETWEEN '20240101' AND '20261231'
GROUP BY YEAR(Fecha)
ORDER BY Anio;

-- Configuración de las metas
DROP TABLE IF EXISTS #Metas_Permisos_Legales;

CREATE TABLE #Metas_Permisos_Legales (
    Anio INT NOT NULL,
    ID_Tipo_Permiso_Legal INT NOT NULL,
    Cantidad INT NOT NULL CHECK (Cantidad >= 0),
    PRIMARY KEY (Anio, ID_Tipo_Permiso_Legal)
);

INSERT INTO #Metas_Permisos_Legales
VALUES
-- 2024
(2024, 1, 0),
(2024, 2, 1),
(2024, 3, 0),
(2024, 4, 4),
(2024, 5, 2),
(2024, 6, 3),

-- 2025
(2025, 1, 0),
(2025, 2, 0),
(2025, 3, 1),
(2025, 4, 5),
(2025, 5, 3),
(2025, 6, 4),

-- 2026
(2026, 1, 1),
(2026, 2, 1),
(2026, 3, 0),
(2026, 4, 6),
(2026, 5, 4),
(2026, 6, 5);

-- Validación de las metas
SELECT
    M.Anio,
    SUM(M.Cantidad) AS Total_Permisos
FROM #Metas_Permisos_Legales AS M
GROUP BY M.Anio
ORDER BY M.Anio;

-- Precisión del cómputo gestacional
UPDATE dbo.Tipos_Permiso_Legal
SET Base_Calculo = N'Días hábiles LS'
WHERE Codigo_Permiso = 'FG';

SELECT *
FROM dbo.Tipos_Permiso_Legal
WHERE Codigo_Permiso = 'FG';

-- Creación de la tabla temporal de candidatos
DROP TABLE IF EXISTS #Candidatos_Permisos_Legales;

CREATE TABLE #Candidatos_Permisos_Legales (
    ID_Candidato INT IDENTITY(1,1) PRIMARY KEY,
    Anio INT NOT NULL,
    ID_Contrato INT NOT NULL,
    ID_Colaborador INT NOT NULL,
    ID_Tipo_Permiso_Legal INT NOT NULL,
    Fecha_Inicio DATE NOT NULL,
    Fecha_Fin DATE NOT NULL,
    Dias_Habiles INT NULL,
    Horas_Absentismo DECIMAL(10,2) NOT NULL,
    Es_Planificado BIT NOT NULL,
    Origen_Registro NVARCHAR(50) NOT NULL
);

-- Generación de candidatos
DECLARE @AnioPL INT,
        @TipoPL INT,
        @DiasPL INT,
        @BasePL NVARCHAR(40);

WHILE 1 = 1
BEGIN

    SET @TipoPL = NULL;

    -- Identificar una meta pendiente
    SELECT TOP (1)
        @AnioPL = M.Anio,
        @TipoPL = M.ID_Tipo_Permiso_Legal,
        @DiasPL = P.Dias_Permiso,
        @BasePL = P.Base_Calculo
    FROM #Metas_Permisos_Legales AS M
    INNER JOIN dbo.Tipos_Permiso_Legal AS P
        ON M.ID_Tipo_Permiso_Legal = P.ID_Tipo_Permiso_Legal
    WHERE M.Cantidad > (
        SELECT COUNT(*)
        FROM #Candidatos_Permisos_Legales AS CP
        WHERE CP.Anio = M.Anio
            AND CP.ID_Tipo_Permiso_Legal =
                M.ID_Tipo_Permiso_Legal
    )
    ORDER BY M.Anio, M.ID_Tipo_Permiso_Legal;

    -- Finalizar cuando se cumplan todas las metas
    IF @TipoPL IS NULL
        BREAK;

    -- Seleccionar una muestra de jornadas disponibles
    ;WITH Muestra AS (
        SELECT TOP (800)
            JD.ID_Contrato,
            JD.ID_Colaborador,
            JD.Fecha
        FROM #Jornadas_Disponibles_Absentismos AS JD
        INNER JOIN dbo.Colaboradores AS CL
            ON JD.ID_Colaborador = CL.ID_Colaborador
        WHERE YEAR(JD.Fecha) = @AnioPL
            AND (@TipoPL <> 6 OR CL.Sexo = N'Masculino')
            AND NOT EXISTS (
                SELECT 1
                FROM #Candidatos_Permisos_Legales AS CP
                WHERE CP.ID_Colaborador = JD.ID_Colaborador
                    AND CP.Anio = @AnioPL
            )
        ORDER BY NEWID()
    )

    INSERT INTO #Candidatos_Permisos_Legales (
        Anio,
        ID_Contrato,
        ID_Colaborador,
        ID_Tipo_Permiso_Legal,
        Fecha_Inicio,
        Fecha_Fin,
        Dias_Habiles,
        Horas_Absentismo,
        Es_Planificado,
        Origen_Registro
    )
    SELECT TOP (1)
        @AnioPL,
        M.ID_Contrato,
        M.ID_Colaborador,
        @TipoPL,
        M.Fecha,
        D.Fecha_Fin,
        CASE
            WHEN @BasePL = N'Días corridos' THEN NULL
            ELSE @DiasPL
        END,
        H.Horas,
        CASE WHEN @TipoPL = 5 THEN 1 ELSE 0 END,
        N'Manual'
    FROM Muestra AS M
    INNER JOIN dbo.Contratos AS C
        ON M.ID_Contrato = C.ID_Contrato

    -- Determinar la fecha final según la base de cálculo
    CROSS APPLY (
        SELECT
            MIN(X.Fecha) AS Primer_Dia,
            MAX(X.Fecha) AS Fecha_Fin,
            COUNT(*) AS Dias_Computados
        FROM (
            SELECT TOP (@DiasPL)
                TP.Fecha
            FROM dbo.Turnos_Programados AS TP
            INNER JOIN dbo.Calendario AS CA
                ON TP.Fecha = CA.Fecha
            INNER JOIN dbo.Historial_Laboral AS HL
                ON TP.ID_Historial = HL.ID_Historial
            INNER JOIN dbo.Instalaciones AS I
                ON HL.ID_Instalacion = I.ID_Instalacion
            LEFT JOIN dbo.Feriados_Regionales AS FR
                ON FR.ID_Region = I.ID_Region
                AND FR.Fecha = TP.Fecha
            WHERE TP.ID_Contrato = M.ID_Contrato
                AND TP.Fecha BETWEEN M.Fecha
                    AND DATEADD(DAY, 30, M.Fecha)
                AND (
                    @BasePL = N'Días corridos'

                    OR (
                        @BasePL = N'Días hábiles LS'
                        AND DATEDIFF(DAY, '19000101',
                            TP.Fecha) % 7 <> 6
                        AND CA.Es_Feriado = 0
                        AND FR.ID_Feriado_Regional IS NULL
                    )

                    OR (
                        @BasePL = N'Días hábiles LV'
                        AND CA.Es_Dia_Habil = 1
                        AND FR.ID_Feriado_Regional IS NULL
                    )

                    OR (
                        @BasePL = N'Según jornada'
                        AND TP.Horas_Programadas > 0
                        AND TP.Es_Descanso = 0
                        AND TP.Es_Feriado_No_Trabajado = 0
                    )
                )
            ORDER BY TP.Fecha
        ) AS X
    ) AS D

    -- Calcular las horas programadas afectadas
    CROSS APPLY (
        SELECT
            SUM(TP.Horas_Programadas) AS Horas,
            COUNT(*) AS Dias_Cubiertos
        FROM dbo.Turnos_Programados AS TP
        WHERE TP.ID_Contrato = M.ID_Contrato
            AND TP.Fecha BETWEEN M.Fecha AND D.Fecha_Fin
    ) AS H

    WHERE D.Dias_Computados = @DiasPL
        AND D.Primer_Dia = M.Fecha
        AND YEAR(D.Fecha_Fin) = @AnioPL
        AND D.Fecha_Fin <= '20261231'
        AND M.Fecha >= C.Fecha_Ingreso
        AND (
            C.Fecha_Termino_Efectivo IS NULL
            OR C.Fecha_Termino_Efectivo >= D.Fecha_Fin
        )
        AND (
            @TipoPL NOT IN (1, 3)
            OR C.Fecha_Termino_Efectivo IS NULL
            OR C.Fecha_Termino_Efectivo >=
                DATEADD(MONTH, 1, M.Fecha)
        )
        AND H.Horas > 0
        AND H.Dias_Cubiertos =
            DATEDIFF(DAY, M.Fecha, D.Fecha_Fin) + 1

        -- Evitar superposición con absentismos existentes
        AND NOT EXISTS (
            SELECT 1
            FROM dbo.Absentismos AS A
            INNER JOIN dbo.Contratos AS AC
                ON A.ID_Contrato = AC.ID_Contrato
            WHERE AC.ID_Colaborador = M.ID_Colaborador
                AND M.Fecha <= A.Fecha_Fin
                AND D.Fecha_Fin >= A.Fecha_Inicio
        )

    ORDER BY NEWID();

    -- Protección contra ciclos indefinidos
    IF @@ROWCOUNT = 0
    BEGIN
        THROW 51000,
            'No se encontraron candidatos para completar la meta.',
            1;
    END;

END;

-- Validación preliminar
SELECT
    Anio,
    COUNT(*) AS Total_Permisos,
    SUM(Horas_Absentismo) AS Total_Horas
FROM #Candidatos_Permisos_Legales
GROUP BY Anio
ORDER BY Anio;

-- Validación por motivo de permiso
SELECT
    M.Anio,
    P.Nombre_Permiso,
    M.Cantidad AS Meta,
    COUNT(CP.ID_Candidato) AS Generados,
    COUNT(CP.ID_Candidato) - M.Cantidad AS Diferencia
FROM #Metas_Permisos_Legales AS M
INNER JOIN dbo.Tipos_Permiso_Legal AS P
    ON M.ID_Tipo_Permiso_Legal = P.ID_Tipo_Permiso_Legal
LEFT JOIN #Candidatos_Permisos_Legales AS CP
    ON M.Anio = CP.Anio
    AND M.ID_Tipo_Permiso_Legal =
        CP.ID_Tipo_Permiso_Legal
GROUP BY
    M.Anio,
    P.Nombre_Permiso,
    M.Cantidad
ORDER BY M.Anio, P.Nombre_Permiso;

-- Validación de superposiciones
SELECT
    CP.ID_Candidato,
    CP.ID_Colaborador,
    CP.Fecha_Inicio,
    CP.Fecha_Fin,
    A.ID_Absentismo
FROM #Candidatos_Permisos_Legales AS CP
INNER JOIN dbo.Contratos AS C
    ON CP.ID_Colaborador = C.ID_Colaborador
INNER JOIN dbo.Absentismos AS A
    ON C.ID_Contrato = A.ID_Contrato
WHERE CP.Fecha_Inicio <= A.Fecha_Fin
    AND CP.Fecha_Fin >= A.Fecha_Inicio;

-- Validación de vigencia contractual
SELECT CP.*
FROM #Candidatos_Permisos_Legales AS CP
INNER JOIN dbo.Contratos AS C
    ON CP.ID_Contrato = C.ID_Contrato
WHERE CP.Fecha_Inicio < C.Fecha_Ingreso
    OR CP.Fecha_Fin < CP.Fecha_Inicio
    OR CP.Fecha_Fin > '20261231'
    OR CP.ID_Colaborador <> C.ID_Colaborador
    OR (
        C.Fecha_Termino_Efectivo IS NOT NULL
        AND CP.Fecha_Fin > C.Fecha_Termino_Efectivo
    );


-- Conciliación de horas programadas
SELECT
    CP.ID_Candidato,
    CP.Horas_Absentismo AS Horas_Registradas,
    SUM(TP.Horas_Programadas) AS Horas_Programadas
FROM #Candidatos_Permisos_Legales AS CP
LEFT JOIN dbo.Turnos_Programados AS TP
    ON CP.ID_Contrato = TP.ID_Contrato
    AND TP.Fecha BETWEEN CP.Fecha_Inicio
                     AND CP.Fecha_Fin
GROUP BY
    CP.ID_Candidato,
    CP.Horas_Absentismo
HAVING SUM(TP.Horas_Programadas) IS NULL
    OR CP.Horas_Absentismo <> SUM(TP.Horas_Programadas);

-- Inserción de permisos legales
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Validar cantidad de candidatos
    IF (SELECT COUNT(*)
        FROM #Candidatos_Permisos_Legales) <> 40
    BEGIN
        THROW 51001, 'Cantidad de candidatos incorrecta.', 1;
    END;

    -- Evitar una segunda carga
    IF EXISTS (
        SELECT 1
        FROM dbo.Absentismos
        WHERE ID_Tipo_Absentismo = 7
    )
    BEGIN
        THROW 51002, 'Ya existen permisos legales registrados.', 1;
    END;

    -- Insertar permisos legales
    INSERT INTO dbo.Absentismos (
        ID_Contrato,
        ID_Tipo_Absentismo,
        Fecha_Inicio,
        Fecha_Fin,
        Dias_Habiles,
        Horas_Absentismo,
        Es_Planificado,
        Origen_Registro,
        ID_Solicitud_Vacaciones,
        ID_Tipo_Permiso_Legal
    )
    SELECT
        ID_Contrato,
        7,
        Fecha_Inicio,
        Fecha_Fin,
        Dias_Habiles,
        Horas_Absentismo,
        Es_Planificado,
        Origen_Registro,
        NULL,
        ID_Tipo_Permiso_Legal
    FROM #Candidatos_Permisos_Legales;

    -- Confirmar cantidad insertada
    IF @@ROWCOUNT <> 40
    BEGIN
        THROW 51003, 'Carga incompleta de permisos legales.', 1;
    END;

    COMMIT TRANSACTION;

    PRINT '40 permisos legales insertados correctamente.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Validación de la carga definitiva
SELECT
    COUNT(*) AS Total_Absentismos,
    COUNT(ID_Tipo_Permiso_Legal) AS Total_Permisos_Legales,
    SUM(
        CASE WHEN ID_Tipo_Absentismo = 7
             THEN Horas_Absentismo
             ELSE 0
        END
    ) AS Horas_Permisos_Legales
FROM dbo.Absentismos;

-- Actualización de jornadas disponibles
DELETE JD
FROM #Jornadas_Disponibles_Absentismos AS JD
WHERE EXISTS (
    SELECT 1
    FROM #Candidatos_Permisos_Legales AS CP
    WHERE CP.ID_Colaborador = JD.ID_Colaborador
        AND JD.Fecha BETWEEN CP.Fecha_Inicio
                         AND CP.Fecha_Fin
);

-- Conciliación de disponibilidad
SELECT
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles
FROM #Jornadas_Disponibles_Absentismos;

-- Auditoría integral de absentismos
-- Controles generales
;WITH Eventos AS (
    SELECT
        A.*,
        C.ID_Colaborador,
        C.Fecha_Ingreso,
        C.Fecha_Termino_Efectivo
    FROM dbo.Absentismos AS A
    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato
)

SELECT
    'Eventos fuera de vigencia contractual' AS Control,
    COUNT(*) AS Incidencias
FROM Eventos
WHERE Fecha_Inicio < Fecha_Ingreso
    OR (
        Fecha_Termino_Efectivo IS NOT NULL
        AND Fecha_Fin > Fecha_Termino_Efectivo
    )

UNION ALL

SELECT
    'Fechas inconsistentes o fuera del corte',
    COUNT(*)
FROM Eventos
WHERE Fecha_Fin < Fecha_Inicio
    OR Fecha_Fin > '20261231'

UNION ALL

SELECT
    'Superposiciones de absentismos',
    COUNT(*)
FROM Eventos AS A
INNER JOIN Eventos AS B
    ON A.ID_Colaborador = B.ID_Colaborador
    AND A.ID_Absentismo < B.ID_Absentismo
    AND A.Fecha_Inicio <= B.Fecha_Fin
    AND A.Fecha_Fin >= B.Fecha_Inicio

UNION ALL

SELECT
    'Valores negativos de horas',
    COUNT(*)
FROM Eventos
WHERE Horas_Absentismo < 0

UNION ALL

SELECT
    'PCG superiores a 5 dias anuales',
    COUNT(*)
FROM (
    SELECT
        ID_Colaborador,
        YEAR(Fecha_Inicio) AS Anio
    FROM Eventos
    WHERE ID_Tipo_Absentismo = 5
    GROUP BY ID_Colaborador, YEAR(Fecha_Inicio)
    HAVING SUM(Dias_Corridos) > 5
) AS PCG

UNION ALL

SELECT
    'PCG con duracion distinta a una jornada',
    COUNT(*)
FROM Eventos
WHERE ID_Tipo_Absentismo = 5
    AND Fecha_Inicio <> Fecha_Fin;

-- Diagnóstico de horas de absentismo
SELECT
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo,
    COUNT(A.ID_Absentismo) AS Total_Eventos,
    COUNT(A.Horas_Absentismo) AS Horas_Registradas,
    COUNT(A.ID_Absentismo)
        - COUNT(A.Horas_Absentismo) AS Horas_Pendientes,
    SUM(A.Horas_Absentismo) AS Total_Horas
FROM dbo.Tipos_Absentismo AS TA
LEFT JOIN dbo.Absentismos AS A
    ON TA.ID_Tipo_Absentismo = A.ID_Tipo_Absentismo
GROUP BY
    TA.ID_Tipo_Absentismo,
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo
ORDER BY TA.ID_Tipo_Absentismo;

-- Identificación del evento fuera del corte
SELECT
    A.ID_Absentismo,
    A.ID_Contrato,
    C.ID_Colaborador,
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo,
    A.Fecha_Inicio,
    A.Fecha_Fin,
    A.Dias_Corridos,
    A.Horas_Absentismo,
    C.Fecha_Termino_Efectivo
FROM dbo.Absentismos AS A
INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo = TA.ID_Tipo_Absentismo
INNER JOIN dbo.Contratos AS C
    ON A.ID_Contrato = C.ID_Contrato
WHERE A.Fecha_Fin < A.Fecha_Inicio
    OR A.Fecha_Fin > '20261231';

-- Previsualización del cálculo de horas
SELECT
    TA.Codigo_Absentismo,
    COUNT(*) AS Eventos_Pendientes,
    SUM(H.Horas_Calculadas) AS Horas_Calculadas,
    SUM(
        CASE WHEN H.Dias_Programados = 0
             THEN 1 ELSE 0
        END
    ) AS Eventos_Sin_Cobertura
FROM dbo.Absentismos AS A
INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo = TA.ID_Tipo_Absentismo
OUTER APPLY (
    SELECT
        SUM(TP.Horas_Programadas) AS Horas_Calculadas,
        COUNT(*) AS Dias_Programados
    FROM dbo.Turnos_Programados AS TP
    WHERE TP.ID_Contrato = A.ID_Contrato
        AND TP.Fecha BETWEEN A.Fecha_Inicio
                         AND A.Fecha_Fin
        AND TP.Fecha <= '20261231'
) AS H
WHERE A.Horas_Absentismo IS NULL
GROUP BY TA.Codigo_Absentismo
ORDER BY TA.Codigo_Absentismo;

-- Actualización definitiva de horas
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    UPDATE A
    SET A.Horas_Absentismo = H.Horas_Calculadas
    FROM dbo.Absentismos AS A
    CROSS APPLY (
        SELECT
            SUM(TP.Horas_Programadas) AS Horas_Calculadas,
            COUNT(*) AS Dias_Cubiertos
        FROM dbo.Turnos_Programados AS TP
        WHERE TP.ID_Contrato = A.ID_Contrato
            AND TP.Fecha BETWEEN A.Fecha_Inicio
                             AND A.Fecha_Fin
            AND TP.Fecha <= '20261231'
    ) AS H
    WHERE A.Horas_Absentismo IS NULL
        AND H.Horas_Calculadas IS NOT NULL
        AND H.Dias_Cubiertos = DATEDIFF(
            DAY,
            A.Fecha_Inicio,
            CASE
                WHEN A.Fecha_Fin > '20261231'
                    THEN CAST('20261231' AS DATE)
                ELSE A.Fecha_Fin
            END
        ) + 1;

    IF @@ROWCOUNT <> 2508
    BEGIN
        THROW 51004,
            'Cantidad incorrecta de eventos actualizados.',
            1;
    END;

    COMMIT TRANSACTION;

    PRINT '2508 eventos actualizados correctamente.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Validación final de horas registradas
SELECT
    COUNT(*) AS Total_Absentismos,
    COUNT(Horas_Absentismo) AS Eventos_Con_Horas,
    COUNT(*) - COUNT(Horas_Absentismo) AS Eventos_Sin_Horas,
    SUM(Horas_Absentismo) AS Total_Horas_Absentismo
FROM dbo.Absentismos;

-- Conciliación integral de horas
SELECT
    P.Horas_Programadas,
    A.Horas_Absentismo,
    D.Horas_Disponibles,
    P.Horas_Programadas
        - A.Horas_Absentismo
        - D.Horas_Disponibles AS Diferencia
FROM (
    SELECT SUM(Horas_Programadas) AS Horas_Programadas
    FROM dbo.Turnos_Programados
    WHERE Fecha <= '20261231'
) AS P
CROSS JOIN (
    SELECT SUM(Horas_Absentismo) AS Horas_Absentismo
    FROM dbo.Absentismos
) AS A
CROSS JOIN (
    SELECT SUM(Horas_Programadas) AS Horas_Disponibles
    FROM #Jornadas_Disponibles_Absentismos
) AS D;

-- Conciliación de ausencias injustificadas con desvinculaciones
SELECT
    C.ID_Contrato,
    C.ID_Colaborador,
    C.Fecha_Termino_Efectivo,
    COUNT(A.ID_Absentismo) AS Eventos_AI,
    SUM(A.Dias_Habiles) AS Dias_AI,
    MAX(A.Fecha_Fin) AS Ultima_Ausencia,
    DATEDIFF(
        DAY,
        MAX(A.Fecha_Fin),
        C.Fecha_Termino_Efectivo
    ) AS Dias_Entre_Ausencia_Y_Baja
FROM dbo.Contratos AS C
LEFT JOIN dbo.Absentismos AS A
    ON C.ID_Contrato = A.ID_Contrato
    AND A.ID_Tipo_Absentismo = 4
    AND A.Fecha_Fin <= C.Fecha_Termino_Efectivo
WHERE C.ID_Motivo_Desvinculacion = 5
GROUP BY
    C.ID_Contrato,
    C.ID_Colaborador,
    C.Fecha_Termino_Efectivo
ORDER BY C.Fecha_Termino_Efectivo;

-- Generación de candidatos para conciliar desvinculaciones
DROP TABLE IF EXISTS #Candidatos_AI_Desvinculacion;

SELECT
    C.ID_Contrato,
    C.ID_Colaborador,
    C.Fecha_Termino_Efectivo,
    J.Fecha_Inicio,
    J.Fecha_Fin,
    J.Horas_Absentismo
INTO #Candidatos_AI_Desvinculacion
FROM dbo.Contratos AS C

OUTER APPLY (
    SELECT TOP (1)
        J1.Fecha AS Fecha_Inicio,
        J2.Fecha AS Fecha_Fin,
        J1.Horas_Programadas
            + J2.Horas_Programadas AS Horas_Absentismo
    FROM #Jornadas_Disponibles_Absentismos AS J1
    INNER JOIN #Jornadas_Disponibles_Absentismos AS J2
        ON J1.ID_Contrato = J2.ID_Contrato
        AND J2.Fecha = DATEADD(DAY, 1, J1.Fecha)
    WHERE J1.ID_Contrato = C.ID_Contrato
        AND J1.Fecha >= DATEADD(
            DAY, -14, C.Fecha_Termino_Efectivo
        )
        AND J2.Fecha < C.Fecha_Termino_Efectivo
    ORDER BY J2.Fecha DESC
) AS J

WHERE C.ID_Motivo_Desvinculacion = 5;

-- Validación de candidatos
SELECT
    *,
    DATEDIFF(
        DAY,
        Fecha_Fin,
        Fecha_Termino_Efectivo
    ) AS Dias_Entre_Ausencia_Y_Baja,
    CASE
        WHEN Fecha_Inicio IS NULL
            THEN 'Sin jornadas disponibles'
        ELSE 'Candidato valido'
    END AS Estado_Validacion
FROM #Candidatos_AI_Desvinculacion
ORDER BY Fecha_Termino_Efectivo;

-- Carga definitiva de ausencias injustificadas
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Validar los diez candidatos
    IF (
        SELECT COUNT(*)
        FROM #Candidatos_AI_Desvinculacion
        WHERE Fecha_Inicio IS NOT NULL
            AND Fecha_Fin = DATEADD(DAY, 1, Fecha_Inicio)
            AND Horas_Absentismo > 0
    ) <> 10
    BEGIN
        THROW 51005, 'Existen candidatos invalidos.', 1;
    END;

    -- Evitar superposiciones o una segunda carga
    IF EXISTS (
        SELECT 1
        FROM #Candidatos_AI_Desvinculacion AS CP
        INNER JOIN dbo.Contratos AS C
            ON CP.ID_Colaborador = C.ID_Colaborador
        INNER JOIN dbo.Absentismos AS A
            ON C.ID_Contrato = A.ID_Contrato
        WHERE CP.Fecha_Inicio <= A.Fecha_Fin
            AND CP.Fecha_Fin >= A.Fecha_Inicio
    )
    BEGIN
        THROW 51006, 'Existen absentismos superpuestos.', 1;
    END;

    -- Insertar ausencias injustificadas
    INSERT INTO dbo.Absentismos (
        ID_Contrato,
        ID_Tipo_Absentismo,
        Fecha_Inicio,
        Fecha_Fin,
        Dias_Habiles,
        Horas_Absentismo,
        Es_Planificado,
        Origen_Registro,
        ID_Solicitud_Vacaciones,
        ID_Tipo_Permiso_Legal
    )
    SELECT
        ID_Contrato,
        4,
        Fecha_Inicio,
        Fecha_Fin,
        2,
        Horas_Absentismo,
        0,
        N'Control de asistencia',
        NULL,
        NULL
    FROM #Candidatos_AI_Desvinculacion;

    IF @@ROWCOUNT <> 10
    BEGIN
        THROW 51007, 'Carga de ausencias incompleta.', 1;
    END;

    -- Actualizar jornadas disponibles
    DELETE JD
    FROM #Jornadas_Disponibles_Absentismos AS JD
    WHERE EXISTS (
        SELECT 1
        FROM #Candidatos_AI_Desvinculacion AS CP
        WHERE CP.ID_Contrato = JD.ID_Contrato
            AND JD.Fecha BETWEEN CP.Fecha_Inicio
                             AND CP.Fecha_Fin
    );

    IF @@ROWCOUNT <> 20
    BEGIN
        THROW 51008, 'Diferencia en jornadas retiradas.', 1;
    END;

    COMMIT TRANSACTION;

    PRINT 'Conciliacion de ausencias completada correctamente.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Validación de resultados actualizados
SELECT
    COUNT(*) AS Total_Absentismos,
    SUM(
        CASE WHEN ID_Tipo_Absentismo = 4
             THEN 1 ELSE 0 END
    ) AS Eventos_AI,
    SUM(Horas_Absentismo) AS Total_Horas_Absentismo
FROM dbo.Absentismos;

SELECT
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles
FROM #Jornadas_Disponibles_Absentismos;

-- Auditoría de vacaciones
-- Conciliación de solicitudes y días efectivos
;WITH Vacaciones_Efectivas AS (
    SELECT
        ID_Solicitud_Vacaciones,
        SUM(Dias_Habiles) AS Dias_Efectivos
    FROM dbo.Absentismos
    WHERE ID_Tipo_Absentismo = 1
    GROUP BY ID_Solicitud_Vacaciones
)
SELECT
    COUNT(*) AS Total_Solicitudes,
    SUM(S.Dias_Habiles_Solicitados) AS Dias_Solicitados,
    SUM(ISNULL(V.Dias_Efectivos, 0)) AS Dias_Efectivos,
    SUM(
        S.Dias_Habiles_Solicitados
        - ISNULL(V.Dias_Efectivos, 0)
    ) AS Dias_No_Consumidos
FROM dbo.Solicitudes_Vacaciones AS S
LEFT JOIN Vacaciones_Efectivas AS V
    ON S.ID_Solicitud_Vacaciones =
        V.ID_Solicitud_Vacaciones;

-- Integridad entre solicitudes y vacaciones
SELECT
    A.ID_Absentismo,
    A.ID_Contrato,
    A.ID_Solicitud_Vacaciones,
    A.Fecha_Inicio,
    A.Fecha_Fin
FROM dbo.Absentismos AS A
LEFT JOIN dbo.Solicitudes_Vacaciones AS S
    ON A.ID_Solicitud_Vacaciones =
        S.ID_Solicitud_Vacaciones
WHERE A.ID_Tipo_Absentismo = 1
    AND (
        S.ID_Solicitud_Vacaciones IS NULL
        OR A.ID_Contrato <> S.ID_Contrato
        OR A.Fecha_Inicio < S.Fecha_Inicio
        OR A.Fecha_Fin > S.Fecha_Fin
        OR A.Origen_Registro <> S.Origen_Registro
        OR A.Es_Planificado <> S.Es_Planificado
    );

-- Distribución de solicitudes manuales y automáticas
SELECT
    Origen_Registro,
    COUNT(*) AS Total_Solicitudes,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS Porcentaje,
    SUM(Dias_Habiles_Solicitados) AS Dias_Solicitados
FROM dbo.Solicitudes_Vacaciones
GROUP BY Origen_Registro;

-- Selección de solicitudes manuales
DROP TABLE IF EXISTS #Solicitudes_Vacaciones_Manuales;

SELECT TOP (308)
    ID_Solicitud_Vacaciones,
    ID_Contrato,
    Fecha_Inicio,
    Fecha_Fin,
    MONTH(Fecha_Inicio) AS Mes
INTO #Solicitudes_Vacaciones_Manuales
FROM dbo.Solicitudes_Vacaciones
WHERE Origen_Registro = N'Automático'
ORDER BY
    -LOG(
        (CONVERT(FLOAT, CHECKSUM(NEWID()) & 2147483647)
            + 1.0) / 2147483649.0
    )
    / CASE
        WHEN MONTH(Fecha_Inicio) IN (1, 2, 9)
            THEN 2.0
        ELSE 1.0
      END;

-- Validación mensual de candidatos
SELECT
    MONTH(S.Fecha_Inicio) AS Mes,
    COUNT(*) AS Total_Solicitudes,
    COUNT(M.ID_Solicitud_Vacaciones) AS Manuales_Propuestas,
    CAST(
        COUNT(M.ID_Solicitud_Vacaciones) * 100.0
            / COUNT(*)
        AS DECIMAL(5,2)
    ) AS Porcentaje_Manual
FROM dbo.Solicitudes_Vacaciones AS S
LEFT JOIN #Solicitudes_Vacaciones_Manuales AS M
    ON S.ID_Solicitud_Vacaciones =
        M.ID_Solicitud_Vacaciones
GROUP BY MONTH(S.Fecha_Inicio)
ORDER BY Mes;

-- Clasificación definitiva de vacaciones
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Validar cantidad de solicitudes seleccionadas
    IF (
        SELECT COUNT(*)
        FROM #Solicitudes_Vacaciones_Manuales
    ) <> 308
    BEGIN
        THROW 51009, 'Cantidad de solicitudes incorrecta.', 1;
    END;

    -- Actualizar solicitudes originales
    UPDATE S
    SET
        S.Origen_Registro = N'Manual',
        S.Es_Planificado = 0
    FROM dbo.Solicitudes_Vacaciones AS S
    INNER JOIN #Solicitudes_Vacaciones_Manuales AS M
        ON S.ID_Solicitud_Vacaciones =
            M.ID_Solicitud_Vacaciones
    WHERE S.Origen_Registro = N'Automático';

    IF @@ROWCOUNT <> 308
    BEGIN
        THROW 51010, 'Actualizacion de solicitudes incompleta.', 1;
    END;

    -- Sincronizar los absentismos correspondientes
    UPDATE A
    SET
        A.Origen_Registro = N'Manual',
        A.Es_Planificado = 0
    FROM dbo.Absentismos AS A
    INNER JOIN #Solicitudes_Vacaciones_Manuales AS M
        ON A.ID_Solicitud_Vacaciones =
            M.ID_Solicitud_Vacaciones
    WHERE A.ID_Tipo_Absentismo = 1;

    -- Verificar coherencia entre ambas tablas
    IF EXISTS (
        SELECT 1
        FROM dbo.Absentismos AS A
        INNER JOIN dbo.Solicitudes_Vacaciones AS S
            ON A.ID_Solicitud_Vacaciones =
                S.ID_Solicitud_Vacaciones
        WHERE A.ID_Tipo_Absentismo = 1
            AND (
                A.Origen_Registro <> S.Origen_Registro
                OR A.Es_Planificado <> S.Es_Planificado
            )
    )
    BEGIN
        THROW 51011, 'Inconsistencia en la clasificacion.', 1;
    END;

    COMMIT TRANSACTION;

    PRINT 'Clasificacion de vacaciones completada.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Validación de solicitudes
SELECT
    Origen_Registro,
    Es_Planificado,
    COUNT(*) AS Total_Solicitudes,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS Porcentaje
FROM dbo.Solicitudes_Vacaciones
GROUP BY
    Origen_Registro,
    Es_Planificado;

-- Validación de vacaciones efectivas
SELECT
    Origen_Registro,
    Es_Planificado,
    COUNT(*) AS Eventos_Vacaciones,
    SUM(Dias_Habiles) AS Dias_Efectivos,
    SUM(Horas_Absentismo) AS Horas_Afectadas
FROM dbo.Absentismos
WHERE ID_Tipo_Absentismo = 1
GROUP BY
    Origen_Registro,
    Es_Planificado;

-- Cálculo del saldo de vacaciones por contrato
DROP TABLE IF EXISTS #Saldos_Vacaciones;

;WITH Base AS (
    SELECT
        C.ID_Contrato,
        C.ID_Colaborador,
        C.Fecha_Ingreso,
        C.Fecha_Termino_Efectivo,
        CASE
            WHEN C.Fecha_Termino_Efectivo <= '20261231'
                THEN C.Fecha_Termino_Efectivo
            ELSE CAST('20261231' AS DATE)
        END AS Fecha_Corte,
        CASE
            WHEN C.Fecha_Termino_Efectivo <= '20261231'
                THEN 'Finalizado'
            ELSE 'Activo'
        END AS Estado_Contrato
    FROM dbo.Contratos AS C
),
Devengo AS (
    SELECT
        *,
        DATEDIFF(MONTH, Fecha_Ingreso, Fecha_Corte)
        - CASE
            WHEN DATEADD(
                MONTH,
                DATEDIFF(MONTH, Fecha_Ingreso, Fecha_Corte),
                Fecha_Ingreso
            ) > Fecha_Corte
                THEN 1 ELSE 0
          END AS Meses_Completos
    FROM Base
),
Consumo AS (
    SELECT
        ID_Contrato,
        SUM(Dias_Habiles) AS Dias_Consumidos
    FROM dbo.Absentismos
    WHERE ID_Tipo_Absentismo = 1
    GROUP BY ID_Contrato
)
SELECT
    D.ID_Contrato,
    D.ID_Colaborador,
    D.Fecha_Ingreso,
    D.Fecha_Corte,
    D.Estado_Contrato,
    D.Meses_Completos,
    CAST(D.Meses_Completos * 1.25
        AS DECIMAL(10,2)) AS Dias_Devengados,
    ISNULL(C.Dias_Consumidos, 0) AS Dias_Consumidos,
    CAST(
        D.Meses_Completos * 1.25
        - ISNULL(C.Dias_Consumidos, 0)
        AS DECIMAL(10,2)
    ) AS Saldo_Teorico
INTO #Saldos_Vacaciones
FROM Devengo AS D
LEFT JOIN Consumo AS C
    ON D.ID_Contrato = C.ID_Contrato;

-- Resumen de saldos
SELECT
    Estado_Contrato,
    COUNT(*) AS Total_Contratos,
    SUM(Dias_Devengados) AS Dias_Devengados,
    SUM(Dias_Consumidos) AS Dias_Consumidos,
    SUM(Saldo_Teorico) AS Saldo_Total,
    SUM(
        CASE WHEN Saldo_Teorico < 0
             THEN 1 ELSE 0 END
    ) AS Contratos_Saldo_Negativo
FROM #Saldos_Vacaciones
GROUP BY Estado_Contrato;

-- Validación de antigüedad y consumo histórico
;WITH Consumo_Historico AS (
    SELECT
        A.ID_Absentismo,
        A.ID_Contrato,
        C.Fecha_Ingreso,
        A.Fecha_Inicio,
        A.Dias_Habiles,
        DATEDIFF(MONTH, C.Fecha_Ingreso, A.Fecha_Inicio)
        - CASE
            WHEN DATEADD(
                MONTH,
                DATEDIFF(MONTH,
                    C.Fecha_Ingreso, A.Fecha_Inicio),
                C.Fecha_Ingreso
            ) > A.Fecha_Inicio
                THEN 1 ELSE 0
          END AS Meses_Completos,
        SUM(A.Dias_Habiles) OVER (
            PARTITION BY A.ID_Contrato
            ORDER BY A.Fecha_Inicio, A.ID_Absentismo
            ROWS UNBOUNDED PRECEDING
        ) AS Consumo_Acumulado
    FROM dbo.Absentismos AS A
    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato
    WHERE A.ID_Tipo_Absentismo = 1
)
SELECT
    *,
    Meses_Completos * 1.25 AS Dias_Devengados,
    Meses_Completos * 1.25
        - Consumo_Acumulado AS Saldo_Teorico
FROM Consumo_Historico
WHERE Fecha_Inicio < DATEADD(YEAR, 1, Fecha_Ingreso)
    OR Consumo_Acumulado > Meses_Completos * 1.25
ORDER BY ID_Contrato, Fecha_Inicio;

-- Asistencia diaria
-- Creación de la vista
CREATE OR ALTER VIEW dbo.vw_Asistencia_Diaria
AS

SELECT
    TP.ID_Turno,
    TP.ID_Contrato,
    C.ID_Colaborador,
    TP.ID_Historial,
    TP.ID_Patron,
    TP.Fecha,
    TP.Es_Descanso,
    TP.Es_Feriado_No_Trabajado,
    TP.Horas_Programadas,

    A.ID_Absentismo,
    A.ID_Tipo_Absentismo,
    TA.Codigo_Absentismo,

    CASE
        WHEN A.ID_Absentismo IS NOT NULL
            THEN TP.Horas_Programadas
        ELSE 0
    END AS Horas_Absentismo,

    CASE
        WHEN A.ID_Absentismo IS NULL
            THEN TP.Horas_Programadas
        ELSE 0
    END AS Horas_Presencia_Simulada,

    CASE
        WHEN TP.Es_Feriado_No_Trabajado = 1
            THEN N'Feriado no trabajado'
        WHEN TP.Es_Descanso = 1
            THEN N'Descanso semanal'
        WHEN TP.Horas_Programadas = 0
            THEN N'Sin jornada programada'
        WHEN A.ID_Absentismo IS NOT NULL
            THEN TA.Nombre_Absentismo
        ELSE N'Asistencia simulada'
    END AS Estado_Asistencia

FROM dbo.Turnos_Programados AS TP

INNER JOIN dbo.Contratos AS C
    ON TP.ID_Contrato = C.ID_Contrato

LEFT JOIN dbo.Absentismos AS A
    ON TP.ID_Contrato = A.ID_Contrato
    AND TP.Fecha BETWEEN A.Fecha_Inicio AND A.Fecha_Fin

LEFT JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo = TA.ID_Tipo_Absentismo

WHERE TP.Fecha <= '20261231';
GO

-- Validación de la vista
SELECT
    COUNT(*) AS Total_Registros,
    SUM(Horas_Programadas) AS Horas_Programadas,
    SUM(Horas_Absentismo) AS Horas_Absentismo,
    SUM(Horas_Presencia_Simulada) AS Horas_Presencia,
    SUM(Horas_Programadas)
        - SUM(Horas_Absentismo)
        - SUM(Horas_Presencia_Simulada) AS Diferencia
FROM dbo.vw_Asistencia_Diaria;

-- Estado General de colaboradores
-- Función de Estado General histórico
CREATE OR ALTER FUNCTION dbo.fn_Estado_General (
    @Fecha_Corte DATE
)
RETURNS TABLE
AS
RETURN
(
    WITH Contrato_Reciente AS (
        SELECT
            C.*,
            ROW_NUMBER() OVER (
                PARTITION BY C.ID_Colaborador
                ORDER BY C.Fecha_Ingreso DESC,
                         C.ID_Contrato DESC
            ) AS Orden
        FROM dbo.Contratos AS C
        WHERE C.Fecha_Ingreso <= @Fecha_Corte
    )

    SELECT
        @Fecha_Corte AS Fecha_Corte,
        CL.ID_Colaborador,
        CL.Codigo_Persona,
        CL.Nombre,
        CL.Apellido,
        CL.Sexo,
        CL.Fecha_Nacimiento,

        -- Edad a la fecha de corte
        DATEDIFF(YEAR, CL.Fecha_Nacimiento, @Fecha_Corte)
        - CASE
            WHEN DATEADD(
                YEAR,
                DATEDIFF(YEAR,
                    CL.Fecha_Nacimiento, @Fecha_Corte),
                CL.Fecha_Nacimiento
            ) > @Fecha_Corte
                THEN 1 ELSE 0
          END AS Edad,

        C.ID_Contrato,
        TC.Nombre_Tipo_Contrato,
        C.Fecha_Ingreso,
        C.Fecha_Vencimiento_Pactado,

        CASE
            WHEN C.Fecha_Termino_Efectivo <= @Fecha_Corte
                THEN C.Fecha_Termino_Efectivo
            ELSE NULL
        END AS Fecha_Termino_Efectivo,

        DATEDIFF(DAY, C.Fecha_Ingreso, F.Fecha_Referencia)
            AS Antiguedad_Dias,

        CASE
            WHEN C.Fecha_Termino_Efectivo <= @Fecha_Corte
                THEN N'Desvinculado'
            ELSE N'Activo'
        END AS Estado_Laboral,

        CASE
            WHEN C.Fecha_Termino_Efectivo <= @Fecha_Corte
                THEN MD.Nombre_Motivo
            ELSE NULL
        END AS Motivo_Desvinculacion,

        H.ID_Historial,
        R.Nombre_Region,
        I.Nombre_Instalacion,
        D.Nombre_Departamento,
        CA.Nombre_Cargo,
        CA.Nivel_Cargo,
        J.Codigo_PHT,
        J.Tipo_Jornada,
        J.Horas_Semanales,

        -- Equivalente a jornada completa de dotacion activa
        CAST(
            CASE
                WHEN C.Fecha_Termino_Efectivo <= @Fecha_Corte
                    THEN 0
                ELSE J.Horas_Semanales
                    / NULLIF(JFT.Horas_Semanales, 0)
            END
            AS DECIMAL(10,4)
        ) AS FTE_Activo

    FROM Contrato_Reciente AS C

    INNER JOIN dbo.Colaboradores AS CL
        ON C.ID_Colaborador = CL.ID_Colaborador

    INNER JOIN dbo.Tipos_Contrato AS TC
        ON C.ID_Tipo_Contrato = TC.ID_Tipo_Contrato

    LEFT JOIN dbo.Motivos_Desvinculacion AS MD
        ON C.ID_Motivo_Desvinculacion =
            MD.ID_Motivo_Desvinculacion

    CROSS APPLY (
        VALUES (
            CASE
                WHEN C.Fecha_Termino_Efectivo <= @Fecha_Corte
                    THEN C.Fecha_Termino_Efectivo
                ELSE @Fecha_Corte
            END
        )
    ) AS F(Fecha_Referencia)

    OUTER APPLY (
        SELECT TOP (1)
            HL.*
        FROM dbo.Historial_Laboral AS HL
        WHERE HL.ID_Contrato = C.ID_Contrato
            AND HL.Fecha_Desde <= F.Fecha_Referencia
            AND (
                HL.Fecha_Hasta IS NULL
                OR HL.Fecha_Hasta >= F.Fecha_Referencia
            )
        ORDER BY HL.Fecha_Desde DESC, HL.ID_Historial DESC
    ) AS H

    LEFT JOIN dbo.Cargos AS CA
        ON H.ID_Cargo = CA.ID_Cargo

    LEFT JOIN dbo.Departamentos AS D
        ON CA.ID_Departamento = D.ID_Departamento

    LEFT JOIN dbo.Instalaciones AS I
        ON H.ID_Instalacion = I.ID_Instalacion

    LEFT JOIN dbo.Regiones AS R
        ON I.ID_Region = R.ID_Region

    LEFT JOIN dbo.Jornadas AS J
        ON H.ID_Jornada = J.ID_Jornada

    OUTER APPLY (
        SELECT TOP (1)
            JT.Horas_Semanales
        FROM dbo.Jornadas AS JT
        WHERE JT.Codigo_PHT = N'FT'
            AND JT.Tipo_Jornada = J.Tipo_Jornada
            AND JT.Fecha_Desde <= @Fecha_Corte
            AND (
                JT.Fecha_Hasta IS NULL
                OR JT.Fecha_Hasta >= @Fecha_Corte
            )
        ORDER BY JT.Fecha_Desde DESC
    ) AS JFT

    WHERE C.Orden = 1
);
GO

-- Creación de la vista Estado General
CREATE OR ALTER VIEW dbo.vw_Estado_General
AS
SELECT *
FROM dbo.fn_Estado_General('20261231');
GO

-- Validación de la vista
SELECT
    Estado_Laboral,
    COUNT(*) AS Total_Colaboradores,
    COUNT(DISTINCT ID_Colaborador) AS Colaboradores_Unicos,
    SUM(FTE_Activo) AS Total_FTE
FROM dbo.vw_Estado_General
GROUP BY Estado_Laboral;

-- Validación de información laboral
SELECT *
FROM dbo.vw_Estado_General
WHERE ID_Historial IS NULL
    OR Nombre_Region IS NULL
    OR Nombre_Instalacion IS NULL
    OR Nombre_Departamento IS NULL
    OR Nombre_Cargo IS NULL
    OR Codigo_PHT IS NULL
    OR Horas_Semanales IS NULL
    OR (
        Estado_Laboral = N'Activo'
        AND FTE_Activo IS NULL
    );

-- Creación del procedimiento almacenado
CREATE OR ALTER PROCEDURE dbo.sp_Estado_General
    @Fecha_Corte DATE = '20261231'
AS
BEGIN

    SET NOCOUNT ON;

    IF @Fecha_Corte IS NULL
        OR @Fecha_Corte < '20150304'
        OR @Fecha_Corte > '20261231'
    BEGIN
        THROW 51012,
            'Fecha fuera del periodo de simulacion.',
            1;
    END;

    SELECT *
    FROM dbo.fn_Estado_General(@Fecha_Corte)
    ORDER BY ID_Colaborador;

END;
GO

-- Prueba del procedimiento almacenado
EXEC dbo.sp_Estado_General
    @Fecha_Corte = '20261231';

EXEC dbo.sp_Estado_General
    @Fecha_Corte = '20241231';

-- Validación de dotación histórica
SELECT
    F.Fecha_Corte,
    E.Dotacion_Activa,
    E.Total_FTE,
    C.Dotacion_Contratos,
    E.Dotacion_Activa - C.Dotacion_Contratos AS Diferencia
FROM (
    VALUES
        (CAST('20231231' AS DATE)),
        (CAST('20241231' AS DATE)),
        (CAST('20251231' AS DATE)),
        (CAST('20261231' AS DATE))
) AS F(Fecha_Corte)

CROSS APPLY (
    SELECT
        COUNT(*) AS Dotacion_Activa,
        SUM(FTE_Activo) AS Total_FTE
    FROM dbo.fn_Estado_General(F.Fecha_Corte)
    WHERE Estado_Laboral = N'Activo'
) AS E

CROSS APPLY (
    SELECT
        COUNT(DISTINCT ID_Colaborador) AS Dotacion_Contratos
    FROM dbo.Contratos
    WHERE Fecha_Ingreso <= F.Fecha_Corte
        AND (
            Fecha_Termino_Efectivo IS NULL
            OR Fecha_Termino_Efectivo > F.Fecha_Corte
        )
) AS C

ORDER BY F.Fecha_Corte;

-- Auditoría final de la base de datos
-- Inventario de tablas y registros
SELECT
    S.name AS Esquema,
    T.name AS Nombre_Tabla,
    SUM(P.rows) AS Total_Registros
FROM sys.tables AS T
INNER JOIN sys.schemas AS S
    ON T.schema_id = S.schema_id
INNER JOIN sys.partitions AS P
    ON T.object_id = P.object_id
WHERE P.index_id IN (0, 1)
    AND T.is_ms_shipped = 0
GROUP BY
    S.name,
    T.name
ORDER BY Total_Registros DESC;

-- Inventario de objetos SQL
SELECT
    type_desc AS Tipo_Objeto,
    COUNT(*) AS Cantidad
FROM sys.objects
WHERE is_ms_shipped = 0
    AND type IN (
        'U',  -- Tablas
        'V',  -- Vistas
        'P',  -- Procedimientos
        'FN', -- Funciones escalares
        'IF', -- Funciones de tabla en linea
        'TF'  -- Funciones de tabla
    )
GROUP BY type_desc
ORDER BY type_desc;

-- Validación de restricciones
SELECT
    OBJECT_NAME(parent_object_id) AS Tabla,
    name AS Restriccion,
    'FOREIGN KEY' AS Tipo,
    is_disabled,
    is_not_trusted
FROM sys.foreign_keys
WHERE is_disabled = 1
    OR is_not_trusted = 1

UNION ALL

SELECT
    OBJECT_NAME(parent_object_id),
    name,
    'CHECK',
    is_disabled,
    is_not_trusted
FROM sys.check_constraints
WHERE is_disabled = 1
    OR is_not_trusted = 1;

-- Comprobación de integridad de restricciones
DBCC CHECKCONSTRAINTS
WITH ALL_CONSTRAINTS;

-- Comprobación de integridad de la base de datos
DBCC CHECKDB ('PeopleAnalytics')
WITH NO_INFOMSGS, ALL_ERRORMSGS;

