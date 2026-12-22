USE PeopleAnalytics;
GO

SELECT
    t.name AS Tabla,
    SUM(p.rows) AS Total_Registros
FROM sys.tables AS t
INNER JOIN sys.partitions AS p
    ON t.object_id = p.object_id
WHERE p.index_id IN (0, 1)
GROUP BY t.name
ORDER BY t.name;

EXEC sp_help 'dbo.Historial_Laboral';

-- Consultar Claves Primarias
USE PeopleAnalytics;
GO

EXEC sp_help 'dbo.Contratos';
EXEC sp_help 'dbo.Cargos';
EXEC sp_help 'dbo.Instalaciones';

-- Creación de Tabla de Jornada
CREATE TABLE dbo.Jornadas (
    ID_Jornada INT IDENTITY(1,1) PRIMARY KEY,
    Codigo_PHT NVARCHAR(10) NOT NULL,
    Tipo_Jornada NVARCHAR(20) NOT NULL,
    Horas_Semanales DECIMAL(5,2) NOT NULL,
    Fecha_Desde DATE NOT NULL,
    Fecha_Hasta DATE NULL,
    Estado BIT NOT NULL DEFAULT 1,

    CONSTRAINT CK_Jornadas_PHT
        CHECK (Codigo_PHT IN ('FT', 'PT30', 'PT20')),

    CONSTRAINT CK_Jornadas_Tipo
        CHECK (Tipo_Jornada IN ('Administrativa', 'Rotativa')),

    CONSTRAINT CK_Jornadas_Horas
        CHECK (
            (Codigo_PHT = 'FT'
                AND Horas_Semanales IN (45, 44, 42, 40))
            OR
            (Codigo_PHT = 'PT30'
                AND Horas_Semanales = 30)
            OR
            (Codigo_PHT = 'PT20'
                AND Horas_Semanales = 20)
        ),

    CONSTRAINT CK_Jornadas_Vigencia
        CHECK (
            Fecha_Hasta IS NULL
            OR Fecha_Hasta >= Fecha_Desde
        ),

    CONSTRAINT UQ_Jornadas_Vigencia
        UNIQUE (
            Codigo_PHT,
            Tipo_Jornada,
            Fecha_Desde
        )
);
GO

-- Validación de Jornada
EXEC sp_help 'dbo.Jornadas';

-- Determinar el inicio histórico de los contratos
DECLARE @Fecha_Inicial DATE;

SELECT @Fecha_Inicial = MIN(Fecha_Ingreso)
FROM dbo.Contratos;

-- Insertar catálogo de jornadas
INSERT INTO dbo.Jornadas (
    Codigo_PHT,
    Tipo_Jornada,
    Horas_Semanales,
    Fecha_Desde,
    Fecha_Hasta
)
SELECT
    Codigo_PHT,
    Tipo_Jornada,
    Horas_Semanales,
    Fecha_Desde,
    Fecha_Hasta
FROM (
    VALUES
    -- Full Time administrativa
    ('FT', 'Administrativa', 45,
        @Fecha_Inicial, '20240425'),

    ('FT', 'Administrativa', 44,
        '20240426', '20260425'),

    ('FT', 'Administrativa', 42,
        '20260426', NULL),

    -- Full Time rotativa
    ('FT', 'Rotativa', 45,
        @Fecha_Inicial, '20240425'),

    ('FT', 'Rotativa', 44,
        '20240426', '20260425'),

    ('FT', 'Rotativa', 42,
        '20260426', NULL),

    -- Part Time 30 horas
    ('PT30', 'Administrativa', 30,
        @Fecha_Inicial, NULL),

    ('PT30', 'Rotativa', 30,
        @Fecha_Inicial, NULL),

    -- Part Time 20 horas
    ('PT20', 'Administrativa', 20,
        @Fecha_Inicial, NULL),

    ('PT20', 'Rotativa', 20,
        @Fecha_Inicial, NULL)

) AS J (
    Codigo_PHT,
    Tipo_Jornada,
    Horas_Semanales,
    Fecha_Desde,
    Fecha_Hasta
)
WHERE Fecha_Hasta IS NULL
   OR Fecha_Hasta >= Fecha_Desde;
GO

-- Validación del catálogo de jornadas
SELECT *
FROM dbo.Jornadas
ORDER BY
    Codigo_PHT,
    Tipo_Jornada,
    Fecha_Desde;

-- Jornadas vigentes al cierre de 2026

DECLARE @Fecha_Corte DATE = '20261231';

SELECT *
FROM dbo.Jornadas
WHERE Fecha_Desde <= @Fecha_Corte
    AND (
        Fecha_Hasta IS NULL
        OR Fecha_Hasta >= @Fecha_Corte
    )
    AND Estado = 1;

-- Validación de solapamientos de jornadas

SELECT
    J1.ID_Jornada AS Jornada_1,
    J2.ID_Jornada AS Jornada_2,
    J1.Codigo_PHT,
    J1.Tipo_Jornada,
    J1.Fecha_Desde AS Inicio_1,
    J1.Fecha_Hasta AS Fin_1,
    J2.Fecha_Desde AS Inicio_2,
    J2.Fecha_Hasta AS Fin_2
FROM dbo.Jornadas AS J1
INNER JOIN dbo.Jornadas AS J2
    ON J1.Codigo_PHT = J2.Codigo_PHT
    AND J1.Tipo_Jornada = J2.Tipo_Jornada
    AND J1.ID_Jornada < J2.ID_Jornada
WHERE J1.Fecha_Desde <= ISNULL(J2.Fecha_Hasta, '99991231')
    AND J2.Fecha_Desde <= ISNULL(J1.Fecha_Hasta, '99991231');

-- Creación de Tabla Historial Laboral

CREATE TABLE dbo.Historial_Laboral (

    ID_Historial INT IDENTITY(1,1) PRIMARY KEY,
    ID_Contrato INT NOT NULL,
    ID_Cargo INT NOT NULL,
    ID_Instalacion INT NOT NULL,
    ID_Jornada INT NOT NULL,
    Fecha_Desde DATE NOT NULL,
    Fecha_Hasta DATE NULL,
    Motivo_Movimiento NVARCHAR(50) NOT NULL,

    -- Relaciones con tablas existentes

    CONSTRAINT FK_Historial_Contratos
        FOREIGN KEY (ID_Contrato)
        REFERENCES dbo.Contratos(ID_Contrato),

    CONSTRAINT FK_Historial_Cargos
        FOREIGN KEY (ID_Cargo)
        REFERENCES dbo.Cargos(ID_Cargo),

    CONSTRAINT FK_Historial_Instalaciones
        FOREIGN KEY (ID_Instalacion)
        REFERENCES dbo.Instalaciones(ID_Instalacion),

    CONSTRAINT FK_Historial_Jornadas
        FOREIGN KEY (ID_Jornada)
        REFERENCES dbo.Jornadas(ID_Jornada),

    -- Validación de fechas

    CONSTRAINT CK_Historial_Fechas
        CHECK (
            Fecha_Hasta IS NULL
            OR Fecha_Hasta >= Fecha_Desde
        ),

    -- Motivos de movimientos permitidos

    CONSTRAINT CK_Historial_Motivo
        CHECK (
            Motivo_Movimiento IN (
                N'Ingreso inicial',
                N'Recontratación',
                N'Ascenso',
                N'Cambio de cargo',
                N'Traslado',
                N'Cambio de jornada',
                N'Reducción legal de jornada',
                N'Movimiento múltiple'
            )
        ),

    -- Evitar asignaciones con igual inicio

    CONSTRAINT UQ_Historial_Contrato_Fecha
        UNIQUE (ID_Contrato, Fecha_Desde)

);

-- Validación de Historial Laboral

EXEC sp_help 'dbo.Historial_Laboral';

SELECT
    name AS Nombre_Tabla,
    create_date AS Fecha_Creacion
FROM sys.tables
WHERE name IN ('Jornadas', 'Historial_Laboral');

-- Validación de la estructura
EXEC sp_help 'dbo.Historial_Laboral';

-- Validación de registros
SELECT COUNT(*) AS Total_Registros
FROM dbo.Historial_Laboral;

-- Exploración de catálogos para Historial Laboral

SELECT *
FROM dbo.Departamentos
ORDER BY ID_Departamento;

SELECT *
FROM dbo.Cargos
ORDER BY ID_Departamento, ID_Cargo;

SELECT *
FROM dbo.Instalaciones
ORDER BY ID_Instalacion;

-- Distribución de contratos por año de ingreso

SELECT
    YEAR(Fecha_Ingreso) AS Anio_Ingreso,
    COUNT(*) AS Total_Contratos,
    SUM(
        CASE
            WHEN Fecha_Termino_Efectivo IS NULL THEN 1
            ELSE 0
        END
    ) AS Contratos_Sin_Termino,
    SUM(
        CASE
            WHEN Fecha_Termino_Efectivo IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS Contratos_Con_Termino
FROM dbo.Contratos
GROUP BY YEAR(Fecha_Ingreso)
ORDER BY Anio_Ingreso;


-- Eliminar únicamente la tabla temporal
-- si existe de una ejecución anterior

DROP TABLE IF EXISTS #Asignacion_Inicial;

-- Clasificación inicial de contratos

;WITH Base_Contratos AS (

    SELECT
        ID_Contrato,
        ID_Colaborador,
        Fecha_Ingreso,
        Fecha_Termino_Efectivo,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Colaborador
            ORDER BY Fecha_Ingreso, ID_Contrato
        ) AS Numero_Contrato,

        ABS(CONVERT(BIGINT,
            CHECKSUM(ID_Contrato, 'Nivel')
        )) % 100 AS Valor_Aleatorio

    FROM dbo.Contratos

),

Distribucion_Cargos AS (

    SELECT
        *,
        CASE
            WHEN Valor_Aleatorio < 60
                THEN N'Operativo'
            WHEN Valor_Aleatorio < 75
                THEN N'Administrativo'
            WHEN Valor_Aleatorio < 85
                THEN N'Profesional'
            WHEN Valor_Aleatorio < 93
                THEN N'Supervisión'
            WHEN Valor_Aleatorio < 98
                THEN N'Jefatura'
            ELSE N'Gerencia'
        END AS Nivel_Asignado

    FROM Base_Contratos

)

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Ingreso,
    Fecha_Termino_Efectivo,
    Numero_Contrato,
    Nivel_Asignado,

    CASE
        WHEN Numero_Contrato = 1
            THEN N'Ingreso inicial'
        ELSE N'Recontratación'
    END AS Motivo_Movimiento

INTO #Asignacion_Inicial

FROM Distribucion_Cargos;

-- Visualizar una muestra de datos

SELECT TOP 30 *
FROM #Asignacion_Inicial
ORDER BY ID_Colaborador, Numero_Contrato;


-- Validar la distribución jerárquica

SELECT
    Nivel_Asignado,
    COUNT(*) AS Total_Contratos,
    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS Porcentaje
FROM #Asignacion_Inicial
GROUP BY Nivel_Asignado
ORDER BY Total_Contratos DESC;


-- Validar ingresos y recontrataciones

SELECT
    Motivo_Movimiento,
    COUNT(*) AS Total_Contratos
FROM #Asignacion_Inicial
GROUP BY Motivo_Movimiento;

-- Ajuste de la distribución jerárquica

;WITH Distribucion_Ajustada AS (

    SELECT
        ID_Contrato,

        NTILE(100) OVER (
            ORDER BY
                HASHBYTES(
                    'SHA2_256',
                    CONCAT(ID_Contrato, '|Nivel')
                ),
                ID_Contrato
        ) AS Grupo

    FROM #Asignacion_Inicial

)

UPDATE A

SET Nivel_Asignado =
    CASE
        WHEN D.Grupo <= 60
            THEN N'Operativo'
        WHEN D.Grupo <= 75
            THEN N'Administrativo'
        WHEN D.Grupo <= 85
            THEN N'Profesional'
        WHEN D.Grupo <= 93
            THEN N'Supervisión'
        WHEN D.Grupo <= 98
            THEN N'Jefatura'
        ELSE N'Gerencia'
    END

FROM #Asignacion_Inicial AS A

INNER JOIN Distribucion_Ajustada AS D
    ON A.ID_Contrato = D.ID_Contrato;

SELECT
    Nivel_Asignado,
    COUNT(*) AS Total_Contratos,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS Porcentaje

FROM #Asignacion_Inicial

GROUP BY Nivel_Asignado
ORDER BY Total_Contratos DESC;

-- Asignación de cargos e instalaciones compatibles

DROP TABLE IF EXISTS #Asignacion_Cargo_Instalacion;

SELECT
    A.*,
    X.ID_Cargo,
    X.Nombre_Cargo,
    X.ID_Departamento,
    X.ID_Instalacion,
    X.Nombre_Instalacion,
    X.Tipo_Instalacion,
    X.Fecha_Apertura

INTO #Asignacion_Cargo_Instalacion

FROM #Asignacion_Inicial AS A

OUTER APPLY (

    SELECT TOP (1)

        C.ID_Cargo,
        C.Nombre_Cargo,
        C.ID_Departamento,
        I.ID_Instalacion,
        I.Nombre_Instalacion,
        I.Tipo_Instalacion,
        I.Fecha_Apertura

    FROM dbo.Cargos AS C

    CROSS JOIN dbo.Instalaciones AS I

    WHERE C.Nivel_Cargo = A.Nivel_Asignado
        AND C.Estado = 1
        AND I.Estado = 1

        -- Validar apertura de la instalación

        AND I.Fecha_Apertura <= A.Fecha_Ingreso

        -- Compatibilidad organizacional

        AND (

            -- Gerencias: Oficina Central
            (
                C.Nivel_Cargo = N'Gerencia'
                AND I.Tipo_Instalacion = N'Oficina Central'
            )

            OR

            (
                C.Nivel_Cargo <> N'Gerencia'

                AND (

                    -- Operaciones, Administración
                    -- y Mantenimiento

                    C.ID_Departamento IN (1, 7, 8)

                    OR

                    -- Comercial

                    (
                        C.ID_Departamento = 2
                        AND I.Tipo_Instalacion IN (
                            N'Oficina Central',
                            N'Sucursal'
                        )
                    )

                    OR

                    -- Logística

                    (
                        C.ID_Departamento = 3
                        AND I.Tipo_Instalacion =
                            N'Centro de Distribución'
                    )

                    OR

                    -- RRHH, Finanzas y Tecnología

                    (
                        C.ID_Departamento IN (4, 5, 6)
                        AND I.Tipo_Instalacion =
                            N'Oficina Central'
                    )

                )
            )

        )

    ORDER BY
        HASHBYTES(
            'SHA2_256',
            CONCAT(
                A.ID_Contrato, '|',
                C.ID_Cargo, '|',
                I.ID_Instalacion
            )
        ),
        C.ID_Cargo,
        I.ID_Instalacion

) AS X;

SELECT TOP 30 *
FROM #Asignacion_Cargo_Instalacion
ORDER BY ID_Colaborador, Numero_Contrato;

SELECT
    COUNT(*) AS Total_Contratos,
    COUNT(DISTINCT ID_Contrato) AS Contratos_Unicos,
    COUNT(ID_Cargo) AS Cargos_Asignados,
    COUNT(ID_Instalacion) AS Instalaciones_Asignadas
FROM #Asignacion_Cargo_Instalacion;

SELECT *
FROM #Asignacion_Cargo_Instalacion
WHERE ID_Cargo IS NULL
    OR ID_Instalacion IS NULL
    OR Fecha_Apertura > Fecha_Ingreso;

SELECT
    Nombre_Instalacion,
    Tipo_Instalacion,
    COUNT(*) AS Total_Contratos
FROM #Asignacion_Cargo_Instalacion
GROUP BY
    Nombre_Instalacion,
    Tipo_Instalacion
ORDER BY Total_Contratos DESC;

-- Asignación de modalidad y tipo de jornada

DROP TABLE IF EXISTS #Asignacion_PHT;

;WITH Base_PHT AS (

    SELECT
        A.*,

        NTILE(100) OVER (
            PARTITION BY Nivel_Asignado
            ORDER BY
                HASHBYTES(
                    'SHA2_256',
                    CONCAT(ID_Contrato, '|PHT')
                ),
                ID_Contrato
        ) AS Grupo_PHT

    FROM #Asignacion_Cargo_Instalacion AS A

)

SELECT
    B.*,

    -- Asignación de modalidad PHT

    CASE

        WHEN Nivel_Asignado IN (
            N'Gerencia',
            N'Jefatura',
            N'Supervisión'
        )
            THEN 'FT'

        WHEN Nivel_Asignado = N'Profesional'
            THEN CASE
                WHEN Grupo_PHT <= 90 THEN 'FT'
                ELSE 'PT30'
            END

        ELSE CASE
            WHEN Grupo_PHT <= 70 THEN 'FT'
            WHEN Grupo_PHT <= 88 THEN 'PT30'
            ELSE 'PT20'
        END

    END AS Codigo_PHT,

    -- Asignación del tipo de jornada

    CASE

        WHEN Tipo_Instalacion = N'Oficina Central'
            THEN N'Administrativa'

        WHEN Nivel_Asignado IN (
            N'Operativo',
            N'Supervisión'
        )
        AND ID_Departamento IN (1, 3, 8)
            THEN N'Rotativa'

        ELSE N'Administrativa'

    END AS Tipo_Jornada

INTO #Asignacion_PHT

FROM Base_PHT AS B;

-- Identificar la jornada vigente al ingreso

DROP TABLE IF EXISTS #Asignacion_Jornada;

SELECT
    A.*,
    J.ID_Jornada,
    J.Horas_Semanales,
    J.Fecha_Desde AS Vigencia_Jornada_Desde,
    J.Fecha_Hasta AS Vigencia_Jornada_Hasta

INTO #Asignacion_Jornada

FROM #Asignacion_PHT AS A

LEFT JOIN dbo.Jornadas AS J

    ON A.Codigo_PHT = J.Codigo_PHT
    AND A.Tipo_Jornada = J.Tipo_Jornada

    AND A.Fecha_Ingreso >= J.Fecha_Desde

    AND (
        J.Fecha_Hasta IS NULL
        OR A.Fecha_Ingreso <= J.Fecha_Hasta
    )

    AND J.Estado = 1;

-- Validación: Visualizar las asignaciones
SELECT TOP 30
    ID_Contrato,
    ID_Colaborador,
    Fecha_Ingreso,
    Nombre_Cargo,
    Nombre_Instalacion,
    Codigo_PHT,
    Tipo_Jornada,
    ID_Jornada,
    Horas_Semanales

FROM #Asignacion_Jornada

ORDER BY ID_Colaborador, Numero_Contrato;

-- Validación: Distribución de modalidades PHT
SELECT
    Codigo_PHT,
    COUNT(*) AS Total_Contratos,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS Porcentaje

FROM #Asignacion_Jornada

GROUP BY Codigo_PHT

ORDER BY Total_Contratos DESC;

-- Validación: Distribución de horas históricas
SELECT
    Codigo_PHT,
    Tipo_Jornada,
    Horas_Semanales,
    COUNT(*) AS Total_Contratos

FROM #Asignacion_Jornada

GROUP BY
    Codigo_PHT,
    Tipo_Jornada,
    Horas_Semanales

ORDER BY
    Codigo_PHT,
    Tipo_Jornada,
    Horas_Semanales DESC;

-- Validación: Integridad de las asignaciones
SELECT
    COUNT(*) AS Total_Contratos,
    COUNT(DISTINCT ID_Contrato) AS Contratos_Unicos,
    COUNT(ID_Jornada) AS Jornadas_Asignadas,
    COUNT(*) - COUNT(ID_Jornada) AS Sin_Jornada

FROM #Asignacion_Jornada;

-- Generación de vigencias históricas
-- Construcción del historial base
-- Incluye reducciones legales de jornada

DROP TABLE IF EXISTS #Historial_Base;

SELECT
    A.ID_Contrato,
    A.ID_Colaborador,
    A.ID_Cargo,
    A.ID_Instalacion,
    J.ID_Jornada,
    A.Codigo_PHT,
    A.Tipo_Jornada,
    J.Horas_Semanales,

    -- Determinar inicio de la asignación

    CASE
        WHEN A.Fecha_Ingreso >= J.Fecha_Desde
            THEN A.Fecha_Ingreso
        ELSE J.Fecha_Desde
    END AS Fecha_Desde,

    -- Determinar fin de la asignación

    CASE
        WHEN A.Fecha_Termino_Efectivo IS NULL
            THEN J.Fecha_Hasta

        WHEN J.Fecha_Hasta IS NULL
            THEN A.Fecha_Termino_Efectivo

        WHEN A.Fecha_Termino_Efectivo <= J.Fecha_Hasta
            THEN A.Fecha_Termino_Efectivo

        ELSE J.Fecha_Hasta
    END AS Fecha_Hasta,

    -- Identificar motivo del movimiento

    CASE
        WHEN A.Fecha_Ingreso >= J.Fecha_Desde
            THEN A.Motivo_Movimiento

        ELSE N'Reducción legal de jornada'
    END AS Motivo_Movimiento

INTO #Historial_Base

FROM #Asignacion_Jornada AS A

INNER JOIN dbo.Jornadas AS J

    ON A.Codigo_PHT = J.Codigo_PHT
    AND A.Tipo_Jornada = J.Tipo_Jornada

    -- Intersección de vigencias

    AND A.Fecha_Ingreso <=
        ISNULL(J.Fecha_Hasta, '99991231')

    AND J.Fecha_Desde <=
        ISNULL(A.Fecha_Termino_Efectivo, '99991231')

    AND J.Estado = 1;

SELECT *
FROM #Historial_Base
WHERE ID_Contrato = 109
ORDER BY Fecha_Desde;

-- Cantidad de registros históricos
SELECT
    COUNT(*) AS Total_Historial,
    COUNT(DISTINCT ID_Contrato) AS Contratos_Unicos,
    COUNT(DISTINCT ID_Colaborador) AS Colaboradores_Unicos
FROM #Historial_Base;

-- Distribución por motivo de movimiento
SELECT
    Motivo_Movimiento,
    COUNT(*) AS Total_Movimientos
FROM #Historial_Base
GROUP BY Motivo_Movimiento
ORDER BY Total_Movimientos DESC;

-- Detectar fechas inconsistentes
SELECT *
FROM #Historial_Base
WHERE Fecha_Hasta < Fecha_Desde;

-- Detectar solapamientos
SELECT
    H1.ID_Contrato,
    H1.Fecha_Desde AS Inicio_1,
    H1.Fecha_Hasta AS Fin_1,
    H2.Fecha_Desde AS Inicio_2,
    H2.Fecha_Hasta AS Fin_2

FROM #Historial_Base AS H1

INNER JOIN #Historial_Base AS H2
    ON H1.ID_Contrato = H2.ID_Contrato
    AND H1.Fecha_Desde < H2.Fecha_Desde

WHERE H2.Fecha_Desde <=
    ISNULL(H1.Fecha_Hasta, '99991231');

-- Detectar interrupciones entre períodos
-- Validar continuidad del historial laboral

;WITH Continuidad AS (

    SELECT
        ID_Contrato,
        ID_Colaborador,
        Fecha_Desde,
        Fecha_Hasta,

        LAG(Fecha_Hasta) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Fecha_Hasta_Anterior,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Numero_Periodo

    FROM #Historial_Base

)

SELECT *
FROM Continuidad

WHERE Numero_Periodo > 1

    AND (
        Fecha_Hasta_Anterior IS NULL

        OR DATEDIFF(
            DAY,
            Fecha_Hasta_Anterior,
            Fecha_Desde
        ) <> 1
    );

-- Validar unicidad de los períodos

SELECT
    ID_Contrato,
    Fecha_Desde,
    COUNT(*) AS Total_Registros

FROM #Historial_Base

GROUP BY
    ID_Contrato,
    Fecha_Desde

HAVING COUNT(*) > 1;

-- Validar límites contractuales del historial

;WITH Resumen_Historial AS (

    SELECT
        ID_Contrato,

        MIN(Fecha_Desde) AS Inicio_Historial,

        MAX(
            ISNULL(Fecha_Hasta, '99991231')
        ) AS Fin_Historial

    FROM #Historial_Base

    GROUP BY ID_Contrato

)

SELECT
    C.ID_Contrato,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo,
    H.Inicio_Historial,
    H.Fin_Historial

FROM dbo.Contratos AS C

LEFT JOIN Resumen_Historial AS H

    ON C.ID_Contrato = H.ID_Contrato

WHERE H.ID_Contrato IS NULL

    OR C.Fecha_Ingreso <> H.Inicio_Historial

    OR ISNULL(
        C.Fecha_Termino_Efectivo, '99991231'
    ) <> H.Fin_Historial;

    
-- Identificación de contratos elegibles
-- para movimientos laborales voluntarios

DROP TABLE IF EXISTS #Contratos_Elegibles;

DECLARE @Fecha_Corte DATE = '20261231';

;WITH Duracion_Contratos AS (

    SELECT
        A.*,

        CASE
            WHEN Fecha_Termino_Efectivo IS NULL
                THEN @Fecha_Corte

            WHEN Fecha_Termino_Efectivo > @Fecha_Corte
                THEN @Fecha_Corte

            ELSE Fecha_Termino_Efectivo

        END AS Fecha_Fin_Analisis

    FROM #Asignacion_Jornada AS A

)

SELECT
    D.*,

    DATEDIFF(
        DAY,
        Fecha_Ingreso,
        Fecha_Fin_Analisis
    ) AS Dias_Contrato,

    DATEADD(
        MONTH,
        6,
        Fecha_Ingreso
    ) AS Fecha_Minima_Movimiento

INTO #Contratos_Elegibles

FROM Duracion_Contratos AS D

WHERE DATEADD(MONTH, 6, Fecha_Ingreso)
    <= Fecha_Fin_Analisis;

-- Contratos elegibles y no elegibles
SELECT
    (SELECT COUNT(*)
     FROM dbo.Contratos) AS Total_Contratos,

    COUNT(*) AS Contratos_Elegibles,

    (SELECT COUNT(*)
     FROM dbo.Contratos) - COUNT(*)
        AS Contratos_No_Elegibles

FROM #Contratos_Elegibles;

-- Distribución por nivel jerárquico
SELECT
    Nivel_Asignado,
    COUNT(*) AS Total_Elegibles,

    MIN(Dias_Contrato) AS Minimo_Dias,

    MAX(Dias_Contrato) AS Maximo_Dias,

    AVG(Dias_Contrato * 1.0) AS Promedio_Dias

FROM #Contratos_Elegibles

GROUP BY Nivel_Asignado

ORDER BY Total_Elegibles DESC;

-- Verificar cumplimiento de antigüedad
SELECT *
FROM #Contratos_Elegibles
WHERE Fecha_Minima_Movimiento > Fecha_Fin_Analisis;
 
-- Generación de movimientos candidatos
-- Clasificación de movimientos laborales candidatos

DROP TABLE IF EXISTS #Movimientos_Candidatos;

;WITH Distribucion_Movimientos AS (

    SELECT
        E.*,

        ROW_NUMBER() OVER (
            ORDER BY
                HASHBYTES(
                    'SHA2_256',
                    CONCAT(ID_Contrato, '|Movimiento')
                ),
                ID_Contrato
        ) AS Orden_Movimiento,

        COUNT(*) OVER () AS Total_Elegibles

    FROM #Contratos_Elegibles AS E

),

Clasificacion_Movimientos AS (

    SELECT
        D.*,

        CASE
            WHEN Orden_Movimiento <=
                FLOOR(Total_Elegibles * 0.08)
                THEN N'Ascenso'

            WHEN Orden_Movimiento <=
                FLOOR(Total_Elegibles * 0.18)
                THEN N'Traslado'

            WHEN Orden_Movimiento <=
                FLOOR(Total_Elegibles * 0.23)
                THEN N'Cambio de cargo'

            WHEN Orden_Movimiento <=
                FLOOR(Total_Elegibles * 0.30)
                THEN N'Cambio de jornada'

            ELSE N'Sin movimiento'

        END AS Tipo_Movimiento_Propuesto

    FROM Distribucion_Movimientos AS D

)

SELECT
    C.*,

    DATEADD(
        DAY,

        ABS(CONVERT(BIGINT,
            CHECKSUM(ID_Contrato, 'FechaMovimiento')
        )) %
        (
            DATEDIFF(
                DAY,
                Fecha_Minima_Movimiento,
                Fecha_Fin_Analisis
            ) + 1
        ),

        Fecha_Minima_Movimiento

    ) AS Fecha_Movimiento

INTO #Movimientos_Candidatos

FROM Clasificacion_Movimientos AS C

WHERE Tipo_Movimiento_Propuesto <> N'Sin movimiento';

-- Distribución de movimientos
SELECT
    Tipo_Movimiento_Propuesto,
    COUNT(*) AS Total_Candidatos
FROM #Movimientos_Candidatos
GROUP BY Tipo_Movimiento_Propuesto
ORDER BY Total_Candidatos DESC;

-- Visualizar los movimientos propuestos
SELECT TOP 30
    ID_Contrato,
    ID_Colaborador,
    Fecha_Ingreso,
    Nombre_Cargo,
    Nombre_Instalacion,
    Codigo_PHT,
    Fecha_Minima_Movimiento,
    Fecha_Movimiento,
    Fecha_Fin_Analisis,
    Tipo_Movimiento_Propuesto

FROM #Movimientos_Candidatos

ORDER BY Fecha_Movimiento;

-- Detectar fechas incorrectas
SELECT *
FROM #Movimientos_Candidatos
WHERE Fecha_Movimiento < Fecha_Minima_Movimiento
    OR Fecha_Movimiento > Fecha_Fin_Analisis;

-- Detectar movimientos duplicados
SELECT
    ID_Contrato,
    COUNT(*) AS Total_Movimientos
FROM #Movimientos_Candidatos
GROUP BY ID_Contrato
HAVING COUNT(*) > 1;

-- Matriz de ascensos permitidos

DROP TABLE IF EXISTS #Rutas_Ascenso;

CREATE TABLE #Rutas_Ascenso (
    ID_Cargo_Origen INT NOT NULL,
    ID_Cargo_Destino INT NOT NULL,

    PRIMARY KEY (
        ID_Cargo_Origen,
        ID_Cargo_Destino
    )
);

INSERT INTO #Rutas_Ascenso (
    ID_Cargo_Origen,
    ID_Cargo_Destino
)
VALUES

    -- Operaciones
    (4, 3),
    (3, 2),
    (2, 1),

    -- Comercial
    (8, 7),
    (7, 6),
    (6, 5),

    -- Logística
    (11, 10),
    (12, 10),
    (10, 9),

    -- Recursos Humanos
    (14, 13),
    (15, 13),

    -- Finanzas
    (17, 16),
    (18, 16),

    -- Tecnología
    (20, 19),
    (21, 19),

    -- Administración
    (23, 22),

    -- Mantenimiento
    (25, 24);

-- Validación de las rutas
SELECT
    R.ID_Cargo_Origen,
    C1.Nombre_Cargo AS Cargo_Origen,
    C1.Nivel_Cargo AS Nivel_Origen,
    R.ID_Cargo_Destino,
    C2.Nombre_Cargo AS Cargo_Destino,
    C2.Nivel_Cargo AS Nivel_Destino,
    D.Nombre_Departamento

FROM #Rutas_Ascenso AS R

INNER JOIN dbo.Cargos AS C1
    ON R.ID_Cargo_Origen = C1.ID_Cargo

INNER JOIN dbo.Cargos AS C2
    ON R.ID_Cargo_Destino = C2.ID_Cargo

INNER JOIN dbo.Departamentos AS D
    ON C1.ID_Departamento = D.ID_Departamento

ORDER BY
    D.ID_Departamento,
    R.ID_Cargo_Origen;


-- Evaluación de candidatos a ascenso

DROP TABLE IF EXISTS #Ascensos_Propuestos;

SELECT
    M.ID_Contrato,
    M.ID_Colaborador,
    M.Fecha_Movimiento,

    M.ID_Cargo AS ID_Cargo_Anterior,
    M.Nombre_Cargo AS Cargo_Anterior,

    X.ID_Cargo AS ID_Cargo_Nuevo,
    X.Nombre_Cargo AS Cargo_Nuevo,
    X.Nivel_Cargo AS Nivel_Nuevo,

    M.ID_Instalacion,
    M.Nombre_Instalacion,
    M.Codigo_PHT,
    M.Tipo_Jornada,

    CASE
        WHEN X.ID_Cargo IS NOT NULL
            THEN N'Aprobado'
        ELSE N'Sin destino compatible'
    END AS Estado_Movimiento

INTO #Ascensos_Propuestos

FROM #Movimientos_Candidatos AS M

OUTER APPLY (

    SELECT TOP (1)
        C.ID_Cargo,
        C.Nombre_Cargo,
        C.Nivel_Cargo

    FROM #Rutas_Ascenso AS R

    INNER JOIN dbo.Cargos AS C
        ON R.ID_Cargo_Destino = C.ID_Cargo

    WHERE R.ID_Cargo_Origen = M.ID_Cargo
        AND C.Estado = 1
        AND C.ID_Departamento = M.ID_Departamento

        -- Compatibilidad con la instalación

        AND (
            C.Nivel_Cargo <> N'Gerencia'
            OR M.Tipo_Instalacion = N'Oficina Central'
        )

        -- Compatibilidad con PHT

        AND (
            (
                C.Nivel_Cargo IN (
                    N'Gerencia',
                    N'Jefatura',
                    N'Supervisión'
                )
                AND M.Codigo_PHT = 'FT'
            )

            OR

            (
                C.Nivel_Cargo = N'Profesional'
                AND M.Codigo_PHT IN ('FT', 'PT30')
            )
        )

        -- Compatibilidad con el tipo de jornada

        AND (
            M.Tipo_Jornada = N'Administrativa'

            OR

            (
                C.Nivel_Cargo = N'Supervisión'
                AND M.Tipo_Jornada = N'Rotativa'
                AND M.ID_Departamento IN (1, 3, 8)
                AND M.Tipo_Instalacion <> N'Oficina Central'
            )
        )

    ORDER BY C.ID_Cargo

) AS X

WHERE M.Tipo_Movimiento_Propuesto = N'Ascenso';


-- Resumen de resultados
SELECT
    Estado_Movimiento,
    COUNT(*) AS Total_Ascensos
FROM #Ascensos_Propuestos
GROUP BY Estado_Movimiento;

-- Revisar los ascensos aprobados
SELECT *
FROM #Ascensos_Propuestos
WHERE Estado_Movimiento = N'Aprobado'
ORDER BY Fecha_Movimiento;

-- Revisar los ascensos no aprobados
SELECT *
FROM #Ascensos_Propuestos
WHERE Estado_Movimiento = N'Sin destino compatible'
ORDER BY Cargo_Anterior;

-- Generación de traslados
-- Evaluación de candidatos a traslado

DROP TABLE IF EXISTS #Traslados_Propuestos;

SELECT
    M.ID_Contrato,
    M.ID_Colaborador,
    M.Fecha_Movimiento,
    M.ID_Cargo,
    M.Nombre_Cargo,

    M.ID_Instalacion AS ID_Instalacion_Anterior,
    M.Nombre_Instalacion AS Instalacion_Anterior,

    I1.ID_Region AS ID_Region_Anterior,

    X.ID_Instalacion AS ID_Instalacion_Nueva,
    X.Nombre_Instalacion AS Instalacion_Nueva,
    X.ID_Region AS ID_Region_Nueva,
    X.Fecha_Apertura AS Fecha_Apertura_Destino,

    M.Codigo_PHT,
    M.Tipo_Jornada,

    CASE
        WHEN X.ID_Instalacion IS NOT NULL
            THEN N'Aprobado'
        ELSE N'Sin destino compatible'
    END AS Estado_Movimiento

INTO #Traslados_Propuestos

FROM #Movimientos_Candidatos AS M

INNER JOIN dbo.Instalaciones AS I1
    ON M.ID_Instalacion = I1.ID_Instalacion

OUTER APPLY (

    SELECT TOP (1)
        I.ID_Instalacion,
        I.Nombre_Instalacion,
        I.ID_Region,
        I.Fecha_Apertura

    FROM dbo.Instalaciones AS I

    WHERE I.ID_Instalacion <> M.ID_Instalacion

        AND I.Estado = 1

        AND I.Fecha_Apertura <= M.Fecha_Movimiento

        -- Compatibilidad organizacional

        AND (

            (
                M.Nivel_Asignado = N'Gerencia'
                AND I.Tipo_Instalacion = N'Oficina Central'
            )

            OR

            (
                M.Nivel_Asignado <> N'Gerencia'

                AND (

                    M.ID_Departamento IN (1, 7, 8)

                    OR

                    (
                        M.ID_Departamento = 2
                        AND I.Tipo_Instalacion IN (
                            N'Oficina Central',
                            N'Sucursal'
                        )
                    )

                    OR

                    (
                        M.ID_Departamento = 3
                        AND I.Tipo_Instalacion =
                            N'Centro de Distribución'
                    )

                    OR

                    (
                        M.ID_Departamento IN (4, 5, 6)
                        AND I.Tipo_Instalacion =
                            N'Oficina Central'
                    )

                )
            )
        )

        -- Conservar el tipo de jornada

        AND M.Tipo_Jornada =

            CASE

                WHEN I.Tipo_Instalacion = N'Oficina Central'
                    THEN N'Administrativa'

                WHEN M.Nivel_Asignado IN (
                    N'Operativo',
                    N'Supervisión'
                )
                AND M.ID_Departamento IN (1, 3, 8)
                    THEN N'Rotativa'

                ELSE N'Administrativa'

            END

    -- Priorizar instalaciones de la misma región

    ORDER BY

        CASE
            WHEN I.ID_Region = I1.ID_Region THEN 0
            ELSE 1
        END,

        HASHBYTES(
            'SHA2_256',
            CONCAT(
                M.ID_Contrato, '|Traslado|',
                I.ID_Instalacion
            )
        ),

        I.ID_Instalacion

) AS X

WHERE M.Tipo_Movimiento_Propuesto = N'Traslado';

-- Validación: Resumen de resultados
SELECT
    Estado_Movimiento,
    COUNT(*) AS Total_Traslados

FROM #Traslados_Propuestos

GROUP BY Estado_Movimiento;

-- Validación: Traslados aprobados
SELECT *
FROM #Traslados_Propuestos
WHERE Estado_Movimiento = N'Aprobado'
ORDER BY Fecha_Movimiento;

-- Validación: Clasificación geográfica de los traslados
SELECT

    CASE
        WHEN ID_Region_Anterior = ID_Region_Nueva
            THEN N'Misma región'
        ELSE N'Otra región'
    END AS Tipo_Traslado,

    COUNT(*) AS Total_Traslados

FROM #Traslados_Propuestos

WHERE Estado_Movimiento = N'Aprobado'

GROUP BY

    CASE
        WHEN ID_Region_Anterior = ID_Region_Nueva
            THEN N'Misma región'
        ELSE N'Otra región'
    END;

-- Validación: Detectar inconsistencias
SELECT *
FROM #Traslados_Propuestos

WHERE Estado_Movimiento = N'Aprobado'

    AND (
        ID_Instalacion_Anterior = ID_Instalacion_Nueva

        OR Fecha_Apertura_Destino > Fecha_Movimiento

        OR ID_Instalacion_Nueva IS NULL
    );


-- Cambios de cargo
-- Evaluación de candidatos a cambio de cargo

DROP TABLE IF EXISTS #Cambios_Cargo_Propuestos;

SELECT
    M.ID_Contrato,
    M.ID_Colaborador,
    M.Fecha_Movimiento,
    M.ID_Departamento,
    M.Nivel_Asignado,

    M.ID_Cargo AS ID_Cargo_Anterior,
    M.Nombre_Cargo AS Cargo_Anterior,

    X.ID_Cargo AS ID_Cargo_Nuevo,
    X.Nombre_Cargo AS Cargo_Nuevo,

    M.ID_Instalacion,
    M.Nombre_Instalacion,
    M.Codigo_PHT,
    M.Tipo_Jornada,

    CASE
        WHEN X.ID_Cargo IS NOT NULL
            THEN N'Aprobado'
        ELSE N'Sin destino compatible'
    END AS Estado_Movimiento

INTO #Cambios_Cargo_Propuestos

FROM #Movimientos_Candidatos AS M

OUTER APPLY (

    SELECT TOP (1)
        C.ID_Cargo,
        C.Nombre_Cargo

    FROM dbo.Cargos AS C

    WHERE C.ID_Cargo <> M.ID_Cargo

        AND C.Estado = 1

        -- Mantener departamento

        AND C.ID_Departamento = M.ID_Departamento

        -- Mantener nivel jerárquico

        AND C.Nivel_Cargo = M.Nivel_Asignado

    ORDER BY

        HASHBYTES(
            'SHA2_256',
            CONCAT(
                M.ID_Contrato, '|CambioCargo|',
                C.ID_Cargo
            )
        ),

        C.ID_Cargo

) AS X

WHERE M.Tipo_Movimiento_Propuesto = N'Cambio de cargo';


-- Validación: Resumen de resultados
SELECT
    Estado_Movimiento,
    COUNT(*) AS Total_Cambios_Cargo

FROM #Cambios_Cargo_Propuestos

GROUP BY Estado_Movimiento;

-- Validación: Cambios aprobados
SELECT *
FROM #Cambios_Cargo_Propuestos
WHERE Estado_Movimiento = N'Aprobado'
ORDER BY Fecha_Movimiento;

-- Validación: Cambios no aprobados
SELECT *
FROM #Cambios_Cargo_Propuestos
WHERE Estado_Movimiento = N'Sin destino compatible'
ORDER BY Cargo_Anterior;

-- Validación: Detectar inconsistencias
SELECT
    M.*,
    C1.Nivel_Cargo AS Nivel_Anterior,
    C2.Nivel_Cargo AS Nivel_Nuevo

FROM #Cambios_Cargo_Propuestos AS M

LEFT JOIN dbo.Cargos AS C1
    ON M.ID_Cargo_Anterior = C1.ID_Cargo

LEFT JOIN dbo.Cargos AS C2
    ON M.ID_Cargo_Nuevo = C2.ID_Cargo

WHERE M.Estado_Movimiento = N'Aprobado'

    AND (
        M.ID_Cargo_Anterior = M.ID_Cargo_Nuevo

        OR C1.Nivel_Cargo <> C2.Nivel_Cargo

        OR C1.ID_Departamento <> C2.ID_Departamento

        OR C1.ID_Cargo IS NULL

        OR C2.ID_Cargo IS NULL
    );


-- Cambios voluntarios de jornada
-- Evaluación de candidatos a cambio de jornada

DROP TABLE IF EXISTS #Cambios_Jornada_Propuestos;

SELECT
    M.ID_Contrato,
    M.ID_Colaborador,
    M.Fecha_Movimiento,

    M.ID_Cargo,
    M.Nombre_Cargo,
    M.Nivel_Asignado,

    M.ID_Instalacion,
    M.Nombre_Instalacion,

    M.Tipo_Jornada,

    H.ID_Jornada AS ID_Jornada_Anterior,
    H.Codigo_PHT AS PHT_Anterior,
    H.Horas_Semanales AS Horas_Anteriores,

    X.ID_Jornada AS ID_Jornada_Nueva,
    X.Codigo_PHT AS PHT_Nuevo,
    X.Horas_Semanales AS Horas_Nuevas,

    CASE
        WHEN X.ID_Jornada IS NOT NULL
            THEN N'Aprobado'
        ELSE N'Sin destino compatible'
    END AS Estado_Movimiento

INTO #Cambios_Jornada_Propuestos

FROM #Movimientos_Candidatos AS M

INNER JOIN #Historial_Base AS H

    ON M.ID_Contrato = H.ID_Contrato

    AND M.Fecha_Movimiento >= H.Fecha_Desde

    AND M.Fecha_Movimiento <=
        ISNULL(H.Fecha_Hasta, '99991231')

OUTER APPLY (

    SELECT TOP (1)
        J.ID_Jornada,
        J.Codigo_PHT,
        J.Horas_Semanales

    FROM dbo.Jornadas AS J

    WHERE J.Estado = 1

        -- Cambiar modalidad PHT

        AND J.Codigo_PHT <> H.Codigo_PHT

        -- Conservar tipo de jornada

        AND J.Tipo_Jornada = M.Tipo_Jornada

        -- Respetar vigencia histórica

        AND J.Fecha_Desde <= M.Fecha_Movimiento

        AND ISNULL(J.Fecha_Hasta, '99991231')
            >= M.Fecha_Movimiento

        -- Compatibilidad jerárquica

        AND (

            (
                M.Nivel_Asignado IN (
                    N'Gerencia',
                    N'Jefatura',
                    N'Supervisión'
                )
                AND J.Codigo_PHT = 'FT'
            )

            OR

            (
                M.Nivel_Asignado = N'Profesional'

                AND J.Codigo_PHT IN ('FT', 'PT30')
            )

            OR

            (
                M.Nivel_Asignado IN (
                    N'Administrativo',
                    N'Operativo'
                )

                AND J.Codigo_PHT IN (
                    'FT', 'PT30', 'PT20'
                )
            )

        )

    ORDER BY

        HASHBYTES(
            'SHA2_256',
            CONCAT(
                M.ID_Contrato,
                '|CambioJornada|',
                J.ID_Jornada
            )
        ),

        J.ID_Jornada

) AS X

WHERE M.Tipo_Movimiento_Propuesto =
    N'Cambio de jornada';

-- Validación: Resumen de resultados
SELECT
    Estado_Movimiento,
    COUNT(*) AS Total_Cambios_Jornada

FROM #Cambios_Jornada_Propuestos

GROUP BY Estado_Movimiento;

-- Validación: Cambios aprobados
SELECT *
FROM #Cambios_Jornada_Propuestos
WHERE Estado_Movimiento = N'Aprobado'
ORDER BY Fecha_Movimiento;

-- Validación: Distribución de transiciones PHT
SELECT
    PHT_Anterior,
    PHT_Nuevo,
    COUNT(*) AS Total_Cambios

FROM #Cambios_Jornada_Propuestos

WHERE Estado_Movimiento = N'Aprobado'

GROUP BY
    PHT_Anterior,
    PHT_Nuevo

ORDER BY Total_Cambios DESC;

-- Validación: Detectar inconsistencias
SELECT
    M.*

FROM #Cambios_Jornada_Propuestos AS M

LEFT JOIN dbo.Jornadas AS J

    ON M.ID_Jornada_Nueva = J.ID_Jornada

WHERE M.Estado_Movimiento = N'Aprobado'

    AND (

        M.PHT_Anterior = M.PHT_Nuevo

        OR J.ID_Jornada IS NULL

        OR J.Tipo_Jornada <> M.Tipo_Jornada

        OR M.Fecha_Movimiento < J.Fecha_Desde

        OR M.Fecha_Movimiento >
            ISNULL(J.Fecha_Hasta, '99991231')

        OR (
            M.Nivel_Asignado IN (
                N'Gerencia',
                N'Jefatura',
                N'Supervisión'
            )

            AND M.PHT_Nuevo <> 'FT'
        )

        OR (
            M.Nivel_Asignado = N'Profesional'

            AND M.PHT_Nuevo NOT IN ('FT', 'PT30')
        )

    );


-- Consolidación de movimientos
-- Unificación de movimientos laborales aprobados

DROP TABLE IF EXISTS #Movimientos_Aprobados;

-- Ascensos

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Movimiento,

    ID_Cargo_Nuevo AS ID_Cargo,
    ID_Instalacion,
    Codigo_PHT,
    Tipo_Jornada,

    CAST(N'Ascenso' AS NVARCHAR(50))
        AS Motivo_Movimiento

INTO #Movimientos_Aprobados

FROM #Ascensos_Propuestos

WHERE Estado_Movimiento = N'Aprobado'

UNION ALL

-- Traslados

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Movimiento,

    ID_Cargo,
    ID_Instalacion_Nueva,
    Codigo_PHT,
    Tipo_Jornada,

    N'Traslado'

FROM #Traslados_Propuestos

WHERE Estado_Movimiento = N'Aprobado'

UNION ALL

-- Cambios de cargo

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Movimiento,

    ID_Cargo_Nuevo,
    ID_Instalacion,
    Codigo_PHT,
    Tipo_Jornada,

    N'Cambio de cargo'

FROM #Cambios_Cargo_Propuestos

WHERE Estado_Movimiento = N'Aprobado'

UNION ALL

-- Cambios de jornada

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Movimiento,

    ID_Cargo,
    ID_Instalacion,
    PHT_Nuevo,
    Tipo_Jornada,

    N'Cambio de jornada'

FROM #Cambios_Jornada_Propuestos

WHERE Estado_Movimiento = N'Aprobado';


-- Validación: Visualizar movimientos
SELECT *
FROM #Movimientos_Aprobados
ORDER BY ID_Contrato, Fecha_Movimiento;

-- Validación: Distribución por motivo
SELECT
    Motivo_Movimiento,
    COUNT(*) AS Total_Movimientos
FROM #Movimientos_Aprobados
GROUP BY Motivo_Movimiento
ORDER BY Total_Movimientos DESC;

-- Validación: Integridad de la consolidación
SELECT
    COUNT(*) AS Total_Movimientos,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Unicos,

    COUNT(ID_Cargo) AS Cargos_Asignados,

    COUNT(ID_Instalacion)
        AS Instalaciones_Asignadas,

    COUNT(Codigo_PHT) AS PHT_Asignados,

    COUNT(Tipo_Jornada)
        AS Tipos_Jornada_Asignados

FROM #Movimientos_Aprobados;

-- Validación: Detectar movimientos duplicados
SELECT
    ID_Contrato,
    COUNT(*) AS Total_Movimientos

FROM #Movimientos_Aprobados

GROUP BY ID_Contrato

HAVING COUNT(*) > 1;

-- Validación: Coincidencias con reducciones legales
SELECT
    M.ID_Contrato,
    M.ID_Colaborador,
    M.Fecha_Movimiento,
    M.Motivo_Movimiento,
    H.Motivo_Movimiento AS Motivo_Historico

FROM #Movimientos_Aprobados AS M

INNER JOIN #Historial_Base AS H

    ON M.ID_Contrato = H.ID_Contrato
    AND M.Fecha_Movimiento = H.Fecha_Desde

WHERE H.Motivo_Movimiento =
    N'Reducción legal de jornada';

-- Unificar los acontecimientos laborales
-- Consolidación de acontecimientos laborales

DROP TABLE IF EXISTS #Eventos_Laborales;

SELECT
    ID_Contrato,
    ID_Colaborador,
    ID_Cargo,
    ID_Instalacion,
    Codigo_PHT,
    Tipo_Jornada,

    Fecha_Ingreso AS Fecha_Evento,

    CAST(Motivo_Movimiento AS NVARCHAR(50))
        AS Motivo_Movimiento

INTO #Eventos_Laborales

FROM #Asignacion_Jornada

UNION ALL

SELECT
    ID_Contrato,
    ID_Colaborador,
    ID_Cargo,
    ID_Instalacion,
    Codigo_PHT,
    Tipo_Jornada,
    Fecha_Movimiento,
    Motivo_Movimiento

FROM #Movimientos_Aprobados;


-- Validación de acontecimientos
SELECT
    COUNT(*) AS Total_Eventos,
    COUNT(DISTINCT ID_Contrato) AS Contratos_Unicos,
    COUNT(DISTINCT ID_Colaborador) AS Colaboradores_Unicos
FROM #Eventos_Laborales;


-- Construcción de períodos laborales mediante LEAD

DROP TABLE IF EXISTS #Periodos_Laborales;

;WITH Secuencia_Eventos AS (

    SELECT
        E.*,

        LEAD(Fecha_Evento) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Evento
        ) AS Fecha_Siguiente

    FROM #Eventos_Laborales AS E

)

SELECT
    S.ID_Contrato,
    S.ID_Colaborador,
    S.ID_Cargo,
    S.ID_Instalacion,
    S.Codigo_PHT,
    S.Tipo_Jornada,

    S.Fecha_Evento AS Fecha_Desde,

    CASE

        WHEN S.Fecha_Siguiente IS NOT NULL

            THEN DATEADD(
                DAY,
                -1,
                S.Fecha_Siguiente
            )

        ELSE C.Fecha_Termino_Efectivo

    END AS Fecha_Hasta,

    S.Motivo_Movimiento

INTO #Periodos_Laborales

FROM Secuencia_Eventos AS S

INNER JOIN dbo.Contratos AS C

    ON S.ID_Contrato = C.ID_Contrato;

-- Validación de períodos laborales
SELECT
    P.*,
    C.Nombre_Cargo

FROM #Periodos_Laborales AS P

INNER JOIN dbo.Cargos AS C
    ON P.ID_Cargo = C.ID_Cargo

WHERE P.ID_Contrato = 317

ORDER BY P.Fecha_Desde;

-- Incorporación de las jornadas históricas
-- Reconstrucción del historial laboral definitivo

DROP TABLE IF EXISTS #Historial_Definitivo;

SELECT
    P.ID_Contrato,
    P.ID_Colaborador,
    P.ID_Cargo,
    P.ID_Instalacion,

    J.ID_Jornada,
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales,

    -- Inicio de la intersección

    CASE
        WHEN P.Fecha_Desde >= J.Fecha_Desde
            THEN P.Fecha_Desde
        ELSE J.Fecha_Desde
    END AS Fecha_Desde,

    -- Término de la intersección

    CASE

        WHEN P.Fecha_Hasta IS NULL
            THEN J.Fecha_Hasta

        WHEN J.Fecha_Hasta IS NULL
            THEN P.Fecha_Hasta

        WHEN P.Fecha_Hasta <= J.Fecha_Hasta
            THEN P.Fecha_Hasta

        ELSE J.Fecha_Hasta

    END AS Fecha_Hasta,

    -- Clasificación del acontecimiento

    CASE

        WHEN P.Fecha_Desde >= J.Fecha_Desde
            THEN P.Motivo_Movimiento

        ELSE N'Reducción legal de jornada'

    END AS Motivo_Movimiento

INTO #Historial_Definitivo

FROM #Periodos_Laborales AS P

INNER JOIN dbo.Jornadas AS J

    ON P.Codigo_PHT = J.Codigo_PHT

    AND P.Tipo_Jornada = J.Tipo_Jornada

    AND P.Fecha_Desde <=
        ISNULL(J.Fecha_Hasta, '99991231')

    AND J.Fecha_Desde <=
        ISNULL(P.Fecha_Hasta, '99991231')

    AND J.Estado = 1;


-- Validación: Comparación con el historial base
SELECT
    (SELECT COUNT(*)
     FROM #Historial_Base)
        AS Registros_Historial_Base,

    COUNT(*) AS Registros_Historial_Definitivo,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Unicos,

    COUNT(DISTINCT ID_Colaborador)
        AS Colaboradores_Unicos

FROM #Historial_Definitivo;

-- Validación: Distribución por motivo de movimiento
SELECT
    Motivo_Movimiento,
    COUNT(*) AS Total_Registros

FROM #Historial_Definitivo

GROUP BY Motivo_Movimiento

ORDER BY Total_Registros DESC;

-- Validación: Revisar trayectorias laborales completas
SELECT
    H.ID_Contrato,
    H.ID_Colaborador,
    C.Nombre_Cargo,
    I.Nombre_Instalacion,
    H.Codigo_PHT,
    H.Tipo_Jornada,
    H.Horas_Semanales,
    H.Fecha_Desde,
    H.Fecha_Hasta,
    H.Motivo_Movimiento

FROM #Historial_Definitivo AS H

INNER JOIN dbo.Cargos AS C
    ON H.ID_Cargo = C.ID_Cargo

INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

WHERE H.ID_Contrato IN (109, 317, 280, 143, 29)

ORDER BY
    H.ID_Contrato,
    H.Fecha_Desde;


-- Auditoría integral del historial definitivo
-- Validación: Fechas y campos obligatorios
-- Auditoría: fechas y campos obligatorios

SELECT *
FROM #Historial_Definitivo
WHERE Fecha_Hasta < Fecha_Desde

    OR ID_Contrato IS NULL
    OR ID_Cargo IS NULL
    OR ID_Instalacion IS NULL
    OR ID_Jornada IS NULL
    OR Fecha_Desde IS NULL
    OR Motivo_Movimiento IS NULL;

-- Validación: Duplicidad de períodos
-- Auditoría: fechas de inicio duplicadas

SELECT
    ID_Contrato,
    Fecha_Desde,
    COUNT(*) AS Total_Registros

FROM #Historial_Definitivo

GROUP BY
    ID_Contrato,
    Fecha_Desde

HAVING COUNT(*) > 1;

-- Validación: Continuidad y solapamientos
-- Auditoría: continuidad del historial definitivo

;WITH Continuidad AS (

    SELECT
        *,

        LAG(Fecha_Hasta) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Fecha_Hasta_Anterior,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Numero_Periodo

    FROM #Historial_Definitivo

)

SELECT *
FROM Continuidad

WHERE Numero_Periodo > 1

    AND (
        Fecha_Hasta_Anterior IS NULL

        OR DATEDIFF(
            DAY,
            Fecha_Hasta_Anterior,
            Fecha_Desde
        ) <> 1
    );

-- Validación: Cobertura de los contratos
-- Auditoría: límites contractuales

;WITH Resumen_Historial AS (

    SELECT
        ID_Contrato,

        MIN(Fecha_Desde) AS Inicio_Historial,

        MAX(
            ISNULL(Fecha_Hasta, '99991231')
        ) AS Fin_Historial

    FROM #Historial_Definitivo

    GROUP BY ID_Contrato

)

SELECT
    C.ID_Contrato,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo,
    H.Inicio_Historial,
    H.Fin_Historial

FROM dbo.Contratos AS C

LEFT JOIN Resumen_Historial AS H
    ON C.ID_Contrato = H.ID_Contrato

WHERE H.ID_Contrato IS NULL

    OR C.Fecha_Ingreso <> H.Inicio_Historial

    OR ISNULL(
        C.Fecha_Termino_Efectivo, '99991231'
    ) <> H.Fin_Historial;

-- Validación: Vigencias de jornadas y apertura de instalaciones
-- Auditoría: compatibilidad temporal

SELECT
    H.*,
    I.Fecha_Apertura,
    J.Fecha_Desde AS Jornada_Desde,
    J.Fecha_Hasta AS Jornada_Hasta

FROM #Historial_Definitivo AS H

LEFT JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

LEFT JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada

WHERE I.ID_Instalacion IS NULL

    OR J.ID_Jornada IS NULL

    OR H.Fecha_Desde < I.Fecha_Apertura

    OR H.Fecha_Desde < J.Fecha_Desde

    OR ISNULL(H.Fecha_Hasta, '99991231') >
        ISNULL(J.Fecha_Hasta, '99991231')

    OR H.Codigo_PHT <> J.Codigo_PHT

    OR H.Tipo_Jornada <> J.Tipo_Jornada

    OR H.Horas_Semanales <> J.Horas_Semanales;


-- Control de dotación al cierre de 2026
-- Dotación al cierre del período simulado

DECLARE @Corte_Auditoria DATE = '20261231';

SELECT
    COUNT(*) AS Asignaciones_Vigentes,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Vigentes,

    COUNT(DISTINCT ID_Colaborador)
        AS Dotacion_Activa

FROM #Historial_Definitivo

WHERE Fecha_Desde <= @Corte_Auditoria

    AND (
        Fecha_Hasta IS NULL
        OR Fecha_Hasta >= @Corte_Auditoria
    );

-- Distribución jerárquica de la dotación activa

SELECT
    C.Nivel_Cargo,
    COUNT(*) AS Total_Colaboradores

FROM #Historial_Definitivo AS H

INNER JOIN dbo.Cargos AS C
    ON H.ID_Cargo = C.ID_Cargo

WHERE H.Fecha_Desde <= '20261231'

    AND (
        H.Fecha_Hasta IS NULL
        OR H.Fecha_Hasta >= '20261231'
    )

GROUP BY C.Nivel_Cargo

ORDER BY Total_Colaboradores DESC;

-- Control de concentración gerencial

SELECT
    C.Nombre_Cargo,
    I.Nombre_Instalacion,
    COUNT(*) AS Total_Gerentes

FROM #Historial_Definitivo AS H

INNER JOIN dbo.Cargos AS C
    ON H.ID_Cargo = C.ID_Cargo

INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

WHERE C.Nivel_Cargo = N'Gerencia'

    AND H.Fecha_Desde <= '20261231'

    AND (
        H.Fecha_Hasta IS NULL
        OR H.Fecha_Hasta >= '20261231'
    )

GROUP BY
    C.Nombre_Cargo,
    I.Nombre_Instalacion;

-- Diagnóstico de la diferencia de dotación
-- Comparación de criterios de vigencia contractual
-- Diagnóstico de la dotación contractual

DECLARE @Fecha_Diagnostico DATE = '20261231';

SELECT
    COUNT(*) AS Total_Contratos,

    SUM(
        CASE
            WHEN Fecha_Termino_Efectivo IS NULL
            THEN 1 ELSE 0
        END
    ) AS Contratos_Sin_Termino,

    SUM(
        CASE
            WHEN Fecha_Termino_Efectivo =
                @Fecha_Diagnostico
            THEN 1 ELSE 0
        END
    ) AS Terminan_En_Fecha_Corte,

    SUM(
        CASE
            WHEN Fecha_Ingreso <= @Fecha_Diagnostico
            AND (
                Fecha_Termino_Efectivo IS NULL
                OR Fecha_Termino_Efectivo >=
                    @Fecha_Diagnostico
            )
            THEN 1 ELSE 0
        END
    ) AS Vigentes_Fecha_Inclusiva,

    SUM(
        CASE
            WHEN Fecha_Ingreso <= @Fecha_Diagnostico
            AND (
                Fecha_Termino_Efectivo IS NULL
                OR Fecha_Termino_Efectivo >
                    @Fecha_Diagnostico
            )
            THEN 1 ELSE 0
        END
    ) AS Vigentes_Despues_De_Cierres

FROM dbo.Contratos;


-- Identificar contratos que terminan el 31 de diciembre
SELECT *
FROM dbo.Contratos
WHERE Fecha_Termino_Efectivo = '20261231'
ORDER BY ID_Colaborador;


-- Diagnóstico de los cargos gerenciales
-- Diagnóstico de asignaciones gerenciales

SELECT
    H.ID_Contrato,
    H.ID_Colaborador,
    C.Nombre_Cargo,
    I.Nombre_Instalacion,
    H.Fecha_Desde,
    H.Fecha_Hasta,
    H.Motivo_Movimiento,

    DATEDIFF(
        DAY,
        H.Fecha_Desde,
        '20261231'
    ) AS Dias_Periodo_Actual

FROM #Historial_Definitivo AS H

INNER JOIN dbo.Cargos AS C
    ON H.ID_Cargo = C.ID_Cargo

INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

WHERE C.Nivel_Cargo = N'Gerencia'

    AND H.Fecha_Desde <= '20261231'

    AND (
        H.Fecha_Hasta IS NULL
        OR H.Fecha_Hasta >= '20261231'
    )

ORDER BY
    C.Nombre_Cargo,
    H.Fecha_Desde,
    H.ID_Contrato;

-- Reconstrucción de períodos gerenciales continuos

DROP TABLE IF EXISTS #Periodos_Gerenciales;

;WITH Secuencia AS (

    SELECT
        H.*,
        C.Nivel_Cargo,

        LAG(H.ID_Cargo) OVER (
            PARTITION BY H.ID_Contrato
            ORDER BY H.Fecha_Desde
        ) AS Cargo_Anterior,

        LAG(H.Fecha_Hasta) OVER (
            PARTITION BY H.ID_Contrato
            ORDER BY H.Fecha_Desde
        ) AS Fin_Anterior

    FROM #Historial_Definitivo AS H

    INNER JOIN dbo.Cargos AS C
        ON H.ID_Cargo = C.ID_Cargo

),

Cambios AS (

    SELECT
        *,

        CASE
            WHEN Cargo_Anterior = ID_Cargo

            AND DATEDIFF(
                DAY,
                Fin_Anterior,
                Fecha_Desde
            ) = 1

                THEN 0

            ELSE 1

        END AS Nuevo_Periodo

    FROM Secuencia

),

Agrupacion AS (

    SELECT
        *,

        SUM(Nuevo_Periodo) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
            ROWS UNBOUNDED PRECEDING
        ) AS Grupo_Periodo

    FROM Cambios

)

SELECT
    ID_Contrato,
    ID_Colaborador,
    ID_Cargo,
    Grupo_Periodo,

    MIN(Fecha_Desde) AS Inicio_Gerencia,

    NULLIF(
        MAX(ISNULL(Fecha_Hasta, '99991231')),
        '99991231'
    ) AS Fin_Gerencia

INTO #Periodos_Gerenciales

FROM Agrupacion

WHERE Nivel_Cargo = N'Gerencia'

GROUP BY
    ID_Contrato,
    ID_Colaborador,
    ID_Cargo,
    Grupo_Periodo;

-- Validación de los períodos gerenciales
SELECT
    P.*,
    C.Nombre_Cargo

FROM #Periodos_Gerenciales AS P

INNER JOIN dbo.Cargos AS C
    ON P.ID_Cargo = C.ID_Cargo

ORDER BY
    C.Nombre_Cargo,
    P.Inicio_Gerencia;

-- Detectar gerencias simultáneas históricas
-- Auditoría de capacidad gerencial histórica

SELECT
    C.Nombre_Cargo,

    P1.ID_Contrato AS Contrato_1,
    P1.Inicio_Gerencia AS Inicio_1,
    P1.Fin_Gerencia AS Fin_1,

    P2.ID_Contrato AS Contrato_2,
    P2.Inicio_Gerencia AS Inicio_2,
    P2.Fin_Gerencia AS Fin_2

FROM #Periodos_Gerenciales AS P1

INNER JOIN #Periodos_Gerenciales AS P2

    ON P1.ID_Cargo = P2.ID_Cargo

    AND P1.ID_Contrato < P2.ID_Contrato

INNER JOIN dbo.Cargos AS C

    ON P1.ID_Cargo = C.ID_Cargo

WHERE P1.Inicio_Gerencia <=
    ISNULL(P2.Fin_Gerencia, '99991231')

    AND P2.Inicio_Gerencia <=
        ISNULL(P1.Fin_Gerencia, '99991231')

ORDER BY
    C.Nombre_Cargo,
    P1.Inicio_Gerencia;

-- Identificar las asignaciones que debemos corregir
-- Clasificación de asignaciones gerenciales

DROP TABLE IF EXISTS #Ajuste_Gerencias;

;WITH Prioridad_Gerencial AS (

    SELECT
        P.*,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Cargo
            ORDER BY
                Inicio_Gerencia,
                ID_Contrato
        ) AS Prioridad

    FROM #Periodos_Gerenciales AS P

)

SELECT
    ID_Contrato,
    ID_Colaborador,
    ID_Cargo AS ID_Cargo_Original,
    Inicio_Gerencia,
    Fin_Gerencia,
    Prioridad,

    CASE
        WHEN ID_Cargo = 1 THEN 2
        WHEN ID_Cargo = 5 THEN 6
    END AS ID_Cargo_Ajustado

INTO #Ajuste_Gerencias

FROM Prioridad_Gerencial

WHERE Prioridad > 1;

-- Validación de los ajustes propuestos
SELECT
    A.ID_Contrato,
    A.ID_Colaborador,
    C1.Nombre_Cargo AS Cargo_Original,
    C2.Nombre_Cargo AS Cargo_Ajustado,
    A.Inicio_Gerencia,
    A.Fin_Gerencia

FROM #Ajuste_Gerencias AS A

INNER JOIN dbo.Cargos AS C1
    ON A.ID_Cargo_Original = C1.ID_Cargo

INNER JOIN dbo.Cargos AS C2
    ON A.ID_Cargo_Ajustado = C2.ID_Cargo

ORDER BY
    Cargo_Original,
    A.Inicio_Gerencia;

-- Crear una versión corregida del historial
-- Crear copia del historial definitivo

DROP TABLE IF EXISTS #Historial_Ajustado;

SELECT *
INTO #Historial_Ajustado
FROM #Historial_Definitivo;


-- Ajustar asignaciones gerenciales

UPDATE H

SET H.ID_Cargo = A.ID_Cargo_Ajustado

FROM #Historial_Ajustado AS H

INNER JOIN #Ajuste_Gerencias AS A

    ON H.ID_Contrato = A.ID_Contrato

    AND H.ID_Cargo = A.ID_Cargo_Original

    AND H.Fecha_Desde >= A.Inicio_Gerencia

    AND H.Fecha_Desde <=
        ISNULL(A.Fin_Gerencia, '99991231');

-- Auditoría posterior al ajuste
-- Validación: Conservación de registros
SELECT
    COUNT(*) AS Total_Registros,
    COUNT(DISTINCT ID_Contrato) AS Total_Contratos,
    COUNT(DISTINCT ID_Colaborador) AS Total_Colaboradores

FROM #Historial_Ajustado;

-- Validación: Capacidad gerencial histórica
-- Detectar gerencias simultáneas

SELECT
    C.Nombre_Cargo,
    H1.ID_Contrato AS Contrato_1,
    H2.ID_Contrato AS Contrato_2,
    H1.Fecha_Desde AS Inicio_1,
    H1.Fecha_Hasta AS Fin_1,
    H2.Fecha_Desde AS Inicio_2,
    H2.Fecha_Hasta AS Fin_2

FROM #Historial_Ajustado AS H1

INNER JOIN #Historial_Ajustado AS H2

    ON H1.ID_Cargo = H2.ID_Cargo
    AND H1.ID_Contrato < H2.ID_Contrato

INNER JOIN dbo.Cargos AS C
    ON H1.ID_Cargo = C.ID_Cargo

WHERE C.Nivel_Cargo = N'Gerencia'

    AND H1.Fecha_Desde <=
        ISNULL(H2.Fecha_Hasta, '99991231')

    AND H2.Fecha_Desde <=
        ISNULL(H1.Fecha_Hasta, '99991231');


-- Validación: Distribución jerárquica al cierre
-- Dotación jerárquica después de desvinculaciones

SELECT
    C.Nivel_Cargo,

    COUNT(DISTINCT H.ID_Colaborador)
        AS Total_Colaboradores

FROM #Historial_Ajustado AS H

INNER JOIN dbo.Cargos AS C
    ON H.ID_Cargo = C.ID_Cargo

INNER JOIN dbo.Contratos AS CT
    ON H.ID_Contrato = CT.ID_Contrato

WHERE H.Fecha_Desde <= '20261231'

    AND (
        H.Fecha_Hasta IS NULL
        OR H.Fecha_Hasta >= '20261231'
    )

    AND (
        CT.Fecha_Termino_Efectivo IS NULL
        OR CT.Fecha_Termino_Efectivo > '20261231'
    )

GROUP BY C.Nivel_Cargo

ORDER BY Total_Colaboradores DESC;


-- Última auditoría de compatibilidad organizacional
-- Auditoría final de compatibilidad organizacional

SELECT
    H.*,
    C.Nombre_Cargo,
    C.Nivel_Cargo,
    C.ID_Departamento,
    I.Nombre_Instalacion,
    I.Tipo_Instalacion

FROM #Historial_Ajustado AS H

INNER JOIN dbo.Cargos AS C
    ON H.ID_Cargo = C.ID_Cargo

INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

WHERE

    -- Compatibilidad gerencial

    (
        C.Nivel_Cargo = N'Gerencia'
        AND I.Tipo_Instalacion <> N'Oficina Central'
    )

    OR

    -- Compatibilidad PHT

    (
        C.Nivel_Cargo IN (
            N'Gerencia',
            N'Jefatura',
            N'Supervisión'
        )
        AND H.Codigo_PHT <> 'FT'
    )

    OR

    (
        C.Nivel_Cargo = N'Profesional'
        AND H.Codigo_PHT NOT IN ('FT', 'PT30')
    )

    OR

    -- Compatibilidad de jornada rotativa

    (
        H.Tipo_Jornada = N'Rotativa'
        AND (
            C.Nivel_Cargo NOT IN (
                N'Operativo',
                N'Supervisión'
            )
            OR C.ID_Departamento NOT IN (1, 3, 8)
            OR I.Tipo_Instalacion = N'Oficina Central'
        )
    )

    OR

    -- Compatibilidad departamental

    (
        C.ID_Departamento IN (4, 5, 6)
        AND I.Tipo_Instalacion <> N'Oficina Central'
    )

    OR

    (
        C.ID_Departamento = 3
        AND I.Tipo_Instalacion <>
            N'Centro de Distribución'
    )

    OR

    (
        C.ID_Departamento = 2
        AND I.Tipo_Instalacion NOT IN (
            N'Oficina Central',
            N'Sucursal'
        )
    );


-- Auditoría de los motivos de movimiento
-- Auditoría de coherencia de movimientos laborales

;WITH Secuencia_Laboral AS (

    SELECT
        H.*,

        LAG(ID_Cargo) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Cargo_Anterior,

        LAG(ID_Instalacion) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Instalacion_Anterior,

        LAG(Codigo_PHT) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS PHT_Anterior,

        LAG(Horas_Semanales) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Horas_Anteriores

    FROM #Historial_Ajustado AS H

)

SELECT *
FROM Secuencia_Laboral

WHERE

    (
        Motivo_Movimiento IN (
            N'Ascenso',
            N'Cambio de cargo'
        )
        AND (
            Cargo_Anterior = ID_Cargo
            OR Cargo_Anterior IS NULL
        )
    )

    OR

    (
        Motivo_Movimiento = N'Traslado'
        AND (
            Instalacion_Anterior = ID_Instalacion
            OR Instalacion_Anterior IS NULL
        )
    )

    OR

    (
        Motivo_Movimiento = N'Cambio de jornada'
        AND (
            PHT_Anterior = Codigo_PHT
            OR PHT_Anterior IS NULL
        )
    )

    OR

    (
        Motivo_Movimiento =
            N'Reducción legal de jornada'
        AND (
            Horas_Anteriores <= Horas_Semanales
            OR Horas_Anteriores IS NULL
            OR PHT_Anterior <> Codigo_PHT
        )
    );

-- Validar rutas de ascenso después del ajuste

;WITH Secuencia_Cargos AS (

    SELECT
        H.*,

        LAG(ID_Cargo) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde
        ) AS Cargo_Anterior

    FROM #Historial_Ajustado AS H

)

SELECT S.*

FROM Secuencia_Cargos AS S

LEFT JOIN #Rutas_Ascenso AS R

    ON S.Cargo_Anterior = R.ID_Cargo_Origen
    AND S.ID_Cargo = R.ID_Cargo_Destino

WHERE S.Motivo_Movimiento = N'Ascenso'

    AND R.ID_Cargo_Origen IS NULL;


-- Carga definitiva de Historial Laboral
-- PeopleAnalytics v1.1

USE PeopleAnalytics;
GO

SET XACT_ABORT ON;

-- Evitar interferir con una transacción previa

IF @@TRANCOUNT <> 0
    THROW 50001, N'Existe una transacción abierta.', 1;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Control preventivo de registros existentes

    IF EXISTS (
        SELECT 1
        FROM dbo.Historial_Laboral
    )
    BEGIN
        THROW 50002,
            N'Historial_Laboral ya contiene registros.',
            1;
    END;

    -- Validar cantidad de registros de origen

    IF (
        SELECT COUNT(*)
        FROM #Historial_Ajustado
    ) <> 1455
    BEGIN
        THROW 50003,
            N'Cantidad de registros de origen incorrecta.',
            1;
    END;

    -- Inserción definitiva

    INSERT INTO dbo.Historial_Laboral (

        ID_Contrato,
        ID_Cargo,
        ID_Instalacion,
        ID_Jornada,
        Fecha_Desde,
        Fecha_Hasta,
        Motivo_Movimiento

    )

    SELECT
        ID_Contrato,
        ID_Cargo,
        ID_Instalacion,
        ID_Jornada,
        Fecha_Desde,
        Fecha_Hasta,
        Motivo_Movimiento

    FROM #Historial_Ajustado;

    -- Capturar cantidad de registros insertados

    DECLARE @Registros_Insertados INT = @@ROWCOUNT;

    -- Validar resultado de la inserción

    IF @Registros_Insertados <> 1455
    BEGIN
        THROW 50004,
            N'La cantidad de registros insertados es incorrecta.',
            1;
    END;

    -- Confirmar transacción

    COMMIT TRANSACTION;

    SELECT
        N'Carga exitosa' AS Resultado,
        @Registros_Insertados AS Registros_Insertados;

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Validación de carga permanente

SELECT
    COUNT(*) AS Total_Registros,
    COUNT(DISTINCT H.ID_Contrato) AS Total_Contratos,
    COUNT(DISTINCT C.ID_Colaborador) AS Total_Colaboradores

FROM dbo.Historial_Laboral AS H

INNER JOIN dbo.Contratos AS C
    ON H.ID_Contrato = C.ID_Contrato;

   
-- Validar cierre de la transacción

SELECT @@TRANCOUNT AS Transacciones_Abiertas;