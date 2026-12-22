USE PeopleAnalytics;
GO

-- PROYECTO 1: WORKFORCE ANALYTICS
-- ETAPA 1: EXPLORACIÓN Y AUDITORÍA
-- Conteo inicial de registros

SELECT 'Colaboradores' AS Tabla, COUNT(*) AS Total_Registros
FROM dbo.Colaboradores

UNION ALL

SELECT 'Contratos', COUNT(*)
FROM dbo.Contratos

UNION ALL

SELECT 'Historial_Laboral', COUNT(*)
FROM dbo.Historial_Laboral

UNION ALL

SELECT 'Cargos', COUNT(*)
FROM dbo.Cargos

UNION ALL

SELECT 'Departamentos', COUNT(*)
FROM dbo.Departamentos

UNION ALL

SELECT 'Instalaciones', COUNT(*)
FROM dbo.Instalaciones

UNION ALL

SELECT 'Regiones', COUNT(*)
FROM dbo.Regiones

UNION ALL

SELECT 'Jornadas', COUNT(*)
FROM dbo.Jornadas

UNION ALL

SELECT 'Tipos_Contrato', COUNT(*)
FROM dbo.Tipos_Contrato

UNION ALL

SELECT 'Motivos_Desvinculacion', COUNT(*)
FROM dbo.Motivos_Desvinculacion

UNION ALL

SELECT 'Calendario', COUNT(*)
FROM dbo.Calendario

ORDER BY Total_Registros DESC;

-- Revisión de la estructura de las tablas
-- Identificación de columnas y tipos de datos

SELECT
    TABLE_NAME AS Tabla,
    ORDINAL_POSITION AS Posicion,
    COLUMN_NAME AS Columna,
    DATA_TYPE AS Tipo_Dato,
    IS_NULLABLE AS Admite_Nulos
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
AND TABLE_NAME IN (
    'Colaboradores',
    'Contratos',
    'Historial_Laboral',
    'Cargos',
    'Departamentos',
    'Instalaciones',
    'Regiones',
    'Jornadas',
    'Tipos_Contrato',
    'Motivos_Desvinculacion',
    'Calendario'
)
ORDER BY
    TABLE_NAME,
    ORDINAL_POSITION;

-- Identificación de las vistas existentes
-- Inventario de vistas existentes

SELECT
    SCHEMA_NAME(schema_id) AS Esquema,
    name AS Nombre_Vista,
    create_date AS Fecha_Creacion,
    modify_date AS Ultima_Modificacion
FROM sys.views
ORDER BY name;

-- Validación de la cobertura temporal
-- Identificar los rangos de fechas
-- Auditoría de cobertura temporal

SELECT
    'Ingreso contractual' AS Variable,
    MIN(Fecha_Ingreso) AS Fecha_Minima,
    MAX(Fecha_Ingreso) AS Fecha_Maxima
FROM dbo.Contratos

UNION ALL

SELECT
    'Termino contractual',
    MIN(Fecha_Termino_Efectivo),
    MAX(Fecha_Termino_Efectivo)
FROM dbo.Contratos

UNION ALL

SELECT
    'Inicio historial laboral',
    MIN(Fecha_Desde),
    MAX(Fecha_Desde)
FROM dbo.Historial_Laboral

UNION ALL

SELECT
    'Termino historial laboral',
    MIN(Fecha_Hasta),
    MAX(Fecha_Hasta)
FROM dbo.Historial_Laboral

UNION ALL

SELECT
    'Calendario',
    MIN(Fecha),
    MAX(Fecha)
FROM dbo.Calendario;

-- Validación de la situación contractual al cierre
-- Situación contractual al corte simulado

DECLARE @Fecha_Corte DATE = '2026-12-31';

SELECT
    CASE
        WHEN Fecha_Ingreso > @Fecha_Corte
            THEN 'Ingreso futuro'

        WHEN Fecha_Termino_Efectivo IS NOT NULL
             AND Fecha_Termino_Efectivo <= @Fecha_Corte
            THEN 'Finalizado'

        ELSE 'Activo'
    END AS Estado_Contrato,

    COUNT(*) AS Total_Contratos,
    COUNT(DISTINCT ID_Colaborador) AS Total_Colaboradores

FROM dbo.Contratos

GROUP BY
    CASE
        WHEN Fecha_Ingreso > @Fecha_Corte
            THEN 'Ingreso futuro'

        WHEN Fecha_Termino_Efectivo IS NOT NULL
             AND Fecha_Termino_Efectivo <= @Fecha_Corte
            THEN 'Finalizado'

        ELSE 'Activo'
    END;

-- Identificación de recontrataciones
-- Cantidad de contratos por colaborador

WITH Contratos_Persona AS (
    SELECT
        ID_Colaborador,
        COUNT(*) AS Cantidad_Contratos
    FROM dbo.Contratos
    GROUP BY ID_Colaborador
)

SELECT
    Cantidad_Contratos,
    COUNT(*) AS Total_Colaboradores
FROM Contratos_Persona
GROUP BY Cantidad_Contratos
ORDER BY Cantidad_Contratos;

-- Auditoría de calidad de datos
USE PeopleAnalytics;
GO

-- PROYECTO 1: WORKFORCE ANALYTICS
-- ETAPA 2: VALIDACIONES DE CALIDAD

SELECT
    'DQ01 - Codigos de persona duplicados' AS Control,
    COUNT(*) AS Incidencias
FROM (
    SELECT Codigo_Persona
    FROM dbo.Colaboradores
    GROUP BY Codigo_Persona
    HAVING COUNT(*) > 1
) AS Duplicados

UNION ALL

SELECT
    'DQ02 - Colaboradores sin contrato',
    COUNT(*)
FROM dbo.Colaboradores AS P
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Contratos AS C
    WHERE C.ID_Colaborador = P.ID_Colaborador
)

UNION ALL

SELECT
    'DQ03 - Termino anterior al ingreso',
    COUNT(*)
FROM dbo.Contratos
WHERE Fecha_Termino_Efectivo < Fecha_Ingreso

UNION ALL

SELECT
    'DQ04 - Contratos finalizados sin motivo',
    COUNT(*)
FROM dbo.Contratos
WHERE Fecha_Termino_Efectivo IS NOT NULL
AND ID_Motivo_Desvinculacion IS NULL

UNION ALL

SELECT
    'DQ05 - Contratos sin termino con motivo de salida',
    COUNT(*)
FROM dbo.Contratos
WHERE Fecha_Termino_Efectivo IS NULL
AND ID_Motivo_Desvinculacion IS NOT NULL

UNION ALL

SELECT
    'DQ06 - Contratos sin historial laboral',
    COUNT(*)
FROM dbo.Contratos AS C
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Historial_Laboral AS H
    WHERE H.ID_Contrato = C.ID_Contrato
)

UNION ALL

SELECT
    'DQ07 - Historial con fechas invertidas',
    COUNT(*)
FROM dbo.Historial_Laboral
WHERE Fecha_Hasta < Fecha_Desde

UNION ALL

SELECT
    'DQ08 - Contratos simultaneos por colaborador',
    COUNT(*)
FROM dbo.Contratos AS C1
INNER JOIN dbo.Contratos AS C2
    ON C1.ID_Colaborador = C2.ID_Colaborador
    AND C1.ID_Contrato < C2.ID_Contrato
    AND C1.Fecha_Ingreso <=
        ISNULL(C2.Fecha_Termino_Efectivo, '99991231')
    AND C2.Fecha_Ingreso <=
        ISNULL(C1.Fecha_Termino_Efectivo, '99991231');

-- Validaciones finales del historial laboral
-- Validaciones de continuidad del historial laboral

;WITH Historial_Ordenado AS (
    SELECT
        H.*,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde, ID_Historial
        ) AS Orden_Inicial,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde DESC, ID_Historial DESC
        ) AS Orden_Final,

        LAG(Fecha_Hasta) OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha_Desde, ID_Historial
        ) AS Termino_Anterior

    FROM dbo.Historial_Laboral AS H
)

SELECT
    'DQ09 - Historial inicial distinto del ingreso' AS Control,
    COUNT(*) AS Incidencias
FROM Historial_Ordenado AS H
INNER JOIN dbo.Contratos AS C
    ON H.ID_Contrato = C.ID_Contrato
WHERE H.Orden_Inicial = 1
AND H.Fecha_Desde <> C.Fecha_Ingreso

UNION ALL

SELECT
    'DQ10 - Periodos laborales superpuestos',
    COUNT(*)
FROM Historial_Ordenado
WHERE Orden_Inicial > 1
AND (
    Termino_Anterior IS NULL
    OR Fecha_Desde <= Termino_Anterior
)

UNION ALL

SELECT
    'DQ11 - Vacios entre periodos laborales',
    COUNT(*)
FROM Historial_Ordenado
WHERE Orden_Inicial > 1
AND DATEDIFF(DAY, Termino_Anterior, Fecha_Desde) > 1

UNION ALL

SELECT
    'DQ12 - Ultimo historial incompatible con contrato',
    COUNT(*)
FROM Historial_Ordenado AS H
INNER JOIN dbo.Contratos AS C
    ON H.ID_Contrato = C.ID_Contrato
WHERE H.Orden_Final = 1
AND ISNULL(H.Fecha_Hasta, '99991231')
    <> ISNULL(C.Fecha_Termino_Efectivo, '99991231')

UNION ALL

SELECT
    'DQ13 - Historial anterior a apertura de instalacion',
    COUNT(*)
FROM dbo.Historial_Laboral AS H
INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion
WHERE H.Fecha_Desde < I.Fecha_Apertura

UNION ALL

SELECT
    'DQ14 - Historial fuera de vigencia de jornada',
    COUNT(*)
FROM dbo.Historial_Laboral AS H
INNER JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada
WHERE H.Fecha_Desde < J.Fecha_Desde
OR (
    J.Fecha_Hasta IS NOT NULL
    AND (
        H.Fecha_Hasta IS NULL
        OR H.Fecha_Hasta > J.Fecha_Hasta
    )
);


-- Desarrollo de indicadores analíticos
USE PeopleAnalytics;
GO

-- PROYECTO 1: WORKFORCE ANALYTICS
-- ETAPA 3: CONSULTAS ANALITICAS
-- Evolucion mensual de dotacion y rotacion

;WITH Meses AS (
    SELECT DISTINCT
        Anio,
        Mes,
        DATEFROMPARTS(Anio, Mes, 1) AS Fecha_Inicio_Mes,
        EOMONTH(Fecha) AS Fecha_Fin_Mes

    FROM dbo.Calendario
    WHERE Anio BETWEEN 2024 AND 2026
),

Indicadores AS (
    SELECT
        M.Anio,
        M.Mes,
        M.Fecha_Inicio_Mes,
        M.Fecha_Fin_Mes,

        -- Dotacion al cierre del mes anterior
        COUNT(DISTINCT CASE
            WHEN C.Fecha_Ingreso < M.Fecha_Inicio_Mes
            AND (
                C.Fecha_Termino_Efectivo IS NULL
                OR C.Fecha_Termino_Efectivo >= M.Fecha_Inicio_Mes
            )
            THEN C.ID_Colaborador
        END) AS Dotacion_Inicial,

        -- Dotacion al cierre del mes actual
        COUNT(DISTINCT CASE
            WHEN C.Fecha_Ingreso <= M.Fecha_Fin_Mes
            AND (
                C.Fecha_Termino_Efectivo IS NULL
                OR C.Fecha_Termino_Efectivo > M.Fecha_Fin_Mes
            )
            THEN C.ID_Colaborador
        END) AS Dotacion_Final,

        -- Contratos iniciados durante el mes
        COUNT(CASE
            WHEN C.Fecha_Ingreso BETWEEN
                M.Fecha_Inicio_Mes AND M.Fecha_Fin_Mes
            THEN C.ID_Contrato
        END) AS Altas,

        -- Contratos finalizados durante el mes
        COUNT(CASE
            WHEN C.Fecha_Termino_Efectivo BETWEEN
                M.Fecha_Inicio_Mes AND M.Fecha_Fin_Mes
            THEN C.ID_Contrato
        END) AS Bajas

    FROM Meses AS M
    CROSS JOIN dbo.Contratos AS C

    GROUP BY
        M.Anio,
        M.Mes,
        M.Fecha_Inicio_Mes,
        M.Fecha_Fin_Mes
)

SELECT
    Anio,
    Mes,
    Fecha_Inicio_Mes,
    Fecha_Fin_Mes,
    Dotacion_Inicial,
    Altas,
    Bajas,
    Dotacion_Final,

    CAST(
        (Dotacion_Inicial + Dotacion_Final) / 2.0
        AS DECIMAL(10,2)
    ) AS Dotacion_Promedio,

    Altas - Bajas AS Variacion_Neta,

    CAST(
        Bajas * 100.0 /
        NULLIF(
            (Dotacion_Inicial + Dotacion_Final) / 2.0,
            0
        )
        AS DECIMAL(10,2)
    ) AS Tasa_Rotacion_Pct,

    -- Control de cuadratura de dotacion
    Dotacion_Final -
        (Dotacion_Inicial + Altas - Bajas)
        AS Diferencia_Control

FROM Indicadores

ORDER BY Anio, Mes;

-- Creación de la vista analítica
USE PeopleAnalytics;
GO

CREATE OR ALTER VIEW dbo.vw_Workforce_Analytics
AS

WITH Meses AS (
    SELECT DISTINCT
        DATEFROMPARTS(Anio, Mes, 1) AS Fecha_Mes,
        EOMONTH(Fecha) AS Fecha_Fin_Mes
    FROM dbo.Calendario
    WHERE Anio BETWEEN 2024 AND 2026
),

Contratos_Ordenados AS (
    SELECT
        C.*,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Colaborador
            ORDER BY Fecha_Ingreso, ID_Contrato
        ) AS Numero_Contrato

    FROM dbo.Contratos AS C
),

Eventos AS (

    -- 1. Dotacion inicial
    SELECT
        M.Fecha_Mes,
        DATEADD(DAY, -1, M.Fecha_Mes) AS Fecha_Referencia,
        C.ID_Contrato,
        'Apertura' AS Tipo_Registro
    FROM Meses AS M
    INNER JOIN Contratos_Ordenados AS C
        ON C.Fecha_Ingreso < M.Fecha_Mes
        AND (
            C.Fecha_Termino_Efectivo IS NULL
            OR C.Fecha_Termino_Efectivo >= M.Fecha_Mes
        )

    UNION ALL

    -- 2. Dotacion final
    SELECT
        M.Fecha_Mes,
        M.Fecha_Fin_Mes,
        C.ID_Contrato,
        'Cierre'
    FROM Meses AS M
    INNER JOIN Contratos_Ordenados AS C
        ON C.Fecha_Ingreso <= M.Fecha_Fin_Mes
        AND (
            C.Fecha_Termino_Efectivo IS NULL
            OR C.Fecha_Termino_Efectivo > M.Fecha_Fin_Mes
        )

    UNION ALL

    -- 3. Altas
    SELECT
        M.Fecha_Mes,
        C.Fecha_Ingreso,
        C.ID_Contrato,
        'Alta'
    FROM Meses AS M
    INNER JOIN Contratos_Ordenados AS C
        ON C.Fecha_Ingreso BETWEEN
            M.Fecha_Mes AND M.Fecha_Fin_Mes

    UNION ALL

    -- 4. Bajas
    SELECT
        M.Fecha_Mes,
        C.Fecha_Termino_Efectivo,
        C.ID_Contrato,
        'Baja'
    FROM Meses AS M
    INNER JOIN Contratos_Ordenados AS C
        ON C.Fecha_Termino_Efectivo BETWEEN
            M.Fecha_Mes AND M.Fecha_Fin_Mes
),

Base_Analitica AS (
    SELECT

        E.Fecha_Mes,
        YEAR(E.Fecha_Mes) AS Anio,
        MONTH(E.Fecha_Mes) AS Mes,
        E.Fecha_Referencia,
        E.Tipo_Registro,

        -- Identificacion
        C.ID_Contrato,
        P.ID_Colaborador,
        P.Codigo_Persona,
        P.Sexo,

        -- Informacion contractual
        C.Fecha_Ingreso,
        C.ID_Tipo_Contrato,
        TC.Nombre_Tipo_Contrato,

        -- Edad a la fecha de referencia
        DATEDIFF(YEAR, P.Fecha_Nacimiento, E.Fecha_Referencia)
        -
        CASE
            WHEN DATEADD(
                YEAR,
                DATEDIFF(
                    YEAR,
                    P.Fecha_Nacimiento,
                    E.Fecha_Referencia
                ),
                P.Fecha_Nacimiento
            ) > E.Fecha_Referencia
            THEN 1
            ELSE 0
        END AS Edad,

        -- Antiguedad contractual
        DATEDIFF(
            DAY,
            C.Fecha_Ingreso,
            E.Fecha_Referencia
        ) AS Antiguedad_Dias,

        -- Recontratacion
        CASE
            WHEN E.Tipo_Registro = 'Alta'
                AND C.Numero_Contrato > 1
            THEN 1
            ELSE 0
        END AS Es_Reingreso,

        -- Historial organizacional vigente
        H.ID_Historial,
        CA.ID_Cargo,
        CA.Nombre_Cargo,
        CA.Nivel_Cargo,
        D.ID_Departamento,
        D.Nombre_Departamento,

        -- Ubicacion geografica
        I.ID_Instalacion,
        I.Nombre_Instalacion,
        I.Tipo_Instalacion,
        I.Ciudad,
        R.ID_Region,
        R.Nombre_Region,
        R.Zona_Geografica,

        -- Jornada
        J.ID_Jornada,
        J.Codigo_PHT,
        J.Tipo_Jornada,
        J.Horas_Semanales,

        -- Motivo visible exclusivamente en las bajas
        MD.Nombre_Motivo,
        MD.Clasificacion_Salida,

        1 AS Cantidad

    FROM Eventos AS E

    INNER JOIN Contratos_Ordenados AS C
        ON E.ID_Contrato = C.ID_Contrato

    INNER JOIN dbo.Colaboradores AS P
        ON C.ID_Colaborador = P.ID_Colaborador

    INNER JOIN dbo.Tipos_Contrato AS TC
        ON C.ID_Tipo_Contrato = TC.ID_Tipo_Contrato

    LEFT JOIN dbo.Historial_Laboral AS H
        ON C.ID_Contrato = H.ID_Contrato
        AND E.Fecha_Referencia >= H.Fecha_Desde
        AND (
            H.Fecha_Hasta IS NULL
            OR E.Fecha_Referencia <= H.Fecha_Hasta
        )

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

    LEFT JOIN dbo.Motivos_Desvinculacion AS MD
        ON C.ID_Motivo_Desvinculacion =
            MD.ID_Motivo_Desvinculacion
        AND E.Tipo_Registro = 'Baja'
)

SELECT
    *,

    CASE
        WHEN Edad < 18 THEN 'Menor de 18'
        WHEN Edad <= 25 THEN '18-25'
        WHEN Edad <= 35 THEN '26-35'
        WHEN Edad <= 45 THEN '36-45'
        WHEN Edad <= 55 THEN '46-55'
        ELSE '56 o mas'
    END AS Rango_Etario,

    CAST(
        Antiguedad_Dias / 365.25
        AS DECIMAL(10,2)
    ) AS Antiguedad_Anios,

    CASE
        WHEN Fecha_Referencia < DATEADD(YEAR, 1, Fecha_Ingreso)
            THEN 'Menos de 1 anio'
        WHEN Fecha_Referencia < DATEADD(YEAR, 2, Fecha_Ingreso)
            THEN '1 a menos de 2 anios'
        WHEN Fecha_Referencia < DATEADD(YEAR, 3, Fecha_Ingreso)
            THEN '2 a menos de 3 anios'
        WHEN Fecha_Referencia < DATEADD(YEAR, 5, Fecha_Ingreso)
            THEN '3 a menos de 5 anios'
        ELSE '5 anios o mas'
    END AS Rango_Antiguedad

FROM Base_Analitica;
GO

-- Validación de nuestra nueva vista
-- Conteo por tipo de registro
SELECT
    Tipo_Registro,
    COUNT(*) AS Total_Registros
FROM dbo.vw_Workforce_Analytics
GROUP BY Tipo_Registro
ORDER BY Tipo_Registro;

-- Validación de registros sin asignación organizacional
SELECT
    COUNT(*) AS Registros_Incompletos
FROM dbo.vw_Workforce_Analytics
WHERE ID_Historial IS NULL
OR ID_Cargo IS NULL
OR ID_Departamento IS NULL
OR ID_Instalacion IS NULL
OR ID_Region IS NULL
OR ID_Jornada IS NULL;

-- Validación de duplicados
SELECT
    Fecha_Mes,
    ID_Contrato,
    Tipo_Registro,
    COUNT(*) AS Total_Registros
FROM dbo.vw_Workforce_Analytics
GROUP BY
    Fecha_Mes,
    ID_Contrato,
    Tipo_Registro
HAVING COUNT(*) > 1;

-- Cuadratura mensual
SELECT
    Fecha_Mes,

    SUM(CASE
        WHEN Tipo_Registro = 'Apertura'
        THEN Cantidad ELSE 0
    END) AS Dotacion_Inicial,

    SUM(CASE
        WHEN Tipo_Registro = 'Alta'
        THEN Cantidad ELSE 0
    END) AS Altas,

    SUM(CASE
        WHEN Tipo_Registro = 'Baja'
        THEN Cantidad ELSE 0
    END) AS Bajas,

    SUM(CASE
        WHEN Tipo_Registro = 'Cierre'
        THEN Cantidad ELSE 0
    END) AS Dotacion_Final

FROM dbo.vw_Workforce_Analytics

GROUP BY Fecha_Mes
ORDER BY Fecha_Mes;

-- Análisis de la composición de la dotación
-- Indicadores generales al cierre de 2026
-- Composicion de la dotacion al cierre de 2026

SELECT
    COUNT(DISTINCT ID_Colaborador) AS Dotacion_Activa,

    CAST(
        AVG(CAST(Edad AS DECIMAL(10,2)))
        AS DECIMAL(10,2)
    ) AS Edad_Promedio,

    CAST(
        AVG(Antiguedad_Dias / 365.25)
        AS DECIMAL(10,2)
    ) AS Antiguedad_Promedio_Anios,

    CAST(
        AVG(Horas_Semanales)
        AS DECIMAL(10,2)
    ) AS Horas_Semanales_Promedio,

    SUM(CASE
        WHEN Codigo_PHT = 'FT' THEN 1 ELSE 0
    END) AS Total_FT,

    SUM(CASE
        WHEN Codigo_PHT IN ('PT20', 'PT30')
        THEN 1 ELSE 0
    END) AS Total_PT

FROM dbo.vw_Workforce_Analytics

WHERE Tipo_Registro = 'Cierre'
AND Fecha_Mes = '2026-12-01';

-- Distribución por dimensiones
-- Distribucion de la dotacion por dimensiones

SELECT
    D.Dimension,
    D.Categoria,

    COUNT(*) AS Dotacion,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (
            PARTITION BY D.Dimension
        )
        AS DECIMAL(10,2)
    ) AS Participacion_Pct

FROM dbo.vw_Workforce_Analytics AS W

CROSS APPLY (
    VALUES
        ('Sexo', W.Sexo),
        ('Region', W.Nombre_Region),
        ('Departamento', W.Nombre_Departamento),
        ('Nivel de cargo', W.Nivel_Cargo),
        ('Jornada PHT', W.Codigo_PHT),
        ('Tipo de contrato', W.Nombre_Tipo_Contrato),
        ('Rango etario', W.Rango_Etario),
        ('Antiguedad', W.Rango_Antiguedad)
) AS D (Dimension, Categoria)

WHERE W.Tipo_Registro = 'Cierre'
AND W.Fecha_Mes = '2026-12-01'

GROUP BY
    D.Dimension,
    D.Categoria

ORDER BY
    D.Dimension,
    Dotacion DESC;


-- Análisis de rotación y contratación anual
-- Indicadores anuales de contratacion y rotacion

;WITH Resumen_Anual AS (
    SELECT
        Anio,

        SUM(CASE
            WHEN Tipo_Registro = 'Apertura'
                AND Mes = 1
            THEN Cantidad ELSE 0
        END) AS Dotacion_Inicial,

        SUM(CASE
            WHEN Tipo_Registro = 'Cierre'
                AND Mes = 12
            THEN Cantidad ELSE 0
        END) AS Dotacion_Final,

        SUM(CASE
            WHEN Tipo_Registro = 'Alta'
            THEN Cantidad ELSE 0
        END) AS Altas,

        SUM(CASE
            WHEN Tipo_Registro = 'Baja'
            THEN Cantidad ELSE 0
        END) AS Bajas,

        SUM(CASE
            WHEN Tipo_Registro IN ('Apertura', 'Cierre')
            THEN Cantidad ELSE 0
        END) / 24.0 AS Dotacion_Promedio,

        SUM(Es_Reingreso) AS Total_Reingresos

    FROM dbo.vw_Workforce_Analytics
    GROUP BY Anio
)

SELECT
    Anio,
    Dotacion_Inicial,
    Altas,
    Bajas,
    Dotacion_Final,

    CAST(
        Dotacion_Promedio AS DECIMAL(10,2)
    ) AS Dotacion_Promedio_Anual,

    Altas - Bajas AS Variacion_Neta,

    Total_Reingresos,

    Altas - Total_Reingresos AS Primeros_Ingresos,

    CAST(
        Bajas * 100.0 /
        NULLIF(Dotacion_Promedio, 0)
        AS DECIMAL(10,2)
    ) AS Tasa_Rotacion_Anual_Pct,

    CAST(
        (Dotacion_Final - Dotacion_Inicial) * 100.0 /
        NULLIF(Dotacion_Inicial, 0)
        AS DECIMAL(10,2)
    ) AS Crecimiento_Anual_Pct

FROM Resumen_Anual
ORDER BY Anio;

-- Rotacion por dimensiones organizacionales - 2026

;WITH Rotacion_Segmentada AS (
    SELECT
        D.Dimension,
        D.Categoria,

        SUM(CASE
            WHEN W.Tipo_Registro = 'Alta'
            THEN W.Cantidad ELSE 0
        END) AS Altas,

        SUM(CASE
            WHEN W.Tipo_Registro = 'Baja'
            THEN W.Cantidad ELSE 0
        END) AS Bajas,

        SUM(CASE
            WHEN W.Tipo_Registro IN ('Apertura', 'Cierre')
            THEN W.Cantidad ELSE 0
        END) / 24.0 AS Dotacion_Promedio

    FROM dbo.vw_Workforce_Analytics AS W

    CROSS APPLY (
        VALUES
            ('Region', W.Nombre_Region),
            ('Instalacion', W.Nombre_Instalacion),
            ('Departamento', W.Nombre_Departamento),
            ('Nivel de cargo', W.Nivel_Cargo)
    ) AS D (Dimension, Categoria)

    WHERE W.Anio = 2026

    GROUP BY
        D.Dimension,
        D.Categoria
)

SELECT
    Dimension,
    Categoria,
    Altas,
    Bajas,

    CAST(
        Dotacion_Promedio AS DECIMAL(10,2)
    ) AS Dotacion_Promedio,

    CAST(
        Bajas * 100.0 /
        NULLIF(Dotacion_Promedio, 0)
        AS DECIMAL(10,2)
    ) AS Tasa_Rotacion_Pct

FROM Rotacion_Segmentada

ORDER BY
    Dimension,
    Tasa_Rotacion_Pct DESC;

-- Análisis de motivos de desvinculación
-- Motivos de desvinculacion por anio

SELECT
    Anio,
    Clasificacion_Salida,
    Nombre_Motivo,

    COUNT(*) AS Total_Bajas,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (
            PARTITION BY Anio
        )
        AS DECIMAL(10,2)
    ) AS Participacion_Pct

FROM dbo.vw_Workforce_Analytics

WHERE Tipo_Registro = 'Baja'

GROUP BY
    Anio,
    Clasificacion_Salida,
    Nombre_Motivo

ORDER BY
    Anio,
    Total_Bajas DESC;

-- Preparación del modelo para Power BI
-- Dimension temporal mensual para Workforce Analytics
GO

CREATE OR ALTER VIEW dbo.vw_Workforce_Meses
AS

SELECT
    Fecha AS Fecha_Mes,
    EOMONTH(Fecha) AS Fecha_Fin_Mes,
    Anio,
    Mes,
    Nombre_Mes,
    Trimestre,

    CONVERT(CHAR(7), Fecha, 120) AS Anio_Mes,

    Anio * 100 + Mes AS Orden_Anio_Mes

FROM dbo.Calendario

WHERE Anio BETWEEN 2024 AND 2026
AND Dia_Mes = 1;

GO

SELECT *
FROM dbo.vw_Workforce_Meses
ORDER BY Fecha_Mes;