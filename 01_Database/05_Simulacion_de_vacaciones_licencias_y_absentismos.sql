USE PeopleAnalytics;
GO

-- Auditoría inicial de feriados nacionales

SELECT
    Anio,
    COUNT(*) AS Total_Dias,
    SUM(CAST(Es_Feriado AS INT)) AS Feriados_Nacionales,
    SUM(CAST(Es_Irrenunciable_Comercio AS INT))
        AS Feriados_Irrenunciables,
    SUM(CAST(Es_Dia_Habil AS INT)) AS Dias_Habiles
FROM dbo.Calendario
GROUP BY Anio
ORDER BY Anio;

-- Detalle histórico de feriados nacionales

SELECT
    Fecha,
    Anio,
    Nombre_Dia,
    Nombre_Feriado,
    Es_Fin_Semana,
    Es_Dia_Habil,
    Es_Irrenunciable_Comercio
FROM dbo.Calendario
WHERE Es_Feriado = 1
ORDER BY Fecha;

-- Estado de la tabla de feriados regionales

SELECT *
FROM dbo.Feriados_Regionales;

SELECT *
FROM dbo.Regiones;

-- Feriado regional permanente:
-- Arica y Parinacota - Ley 20.663

INSERT INTO dbo.Feriados_Regionales
(
    ID_Region,
    Fecha,
    Nombre_Feriado,
    Referencia_Legal
)
SELECT
    1,
    Fecha,
    N'Asalto y Toma del Morro de Arica',
    N'Ley 20.663'
FROM dbo.Calendario AS C
WHERE MONTH(C.Fecha) = 6
  AND DAY(C.Fecha) = 7
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.Feriados_Regionales AS FR
      WHERE FR.ID_Region = 1
        AND FR.Fecha = C.Fecha
  );

-- Verificar feriados regionales incorporados

SELECT
    FR.ID_Feriado_Regional,
    R.Nombre_Region,
    FR.Fecha,
    FR.Nombre_Feriado,
    FR.Referencia_Legal
FROM dbo.Feriados_Regionales AS FR
INNER JOIN dbo.Regiones AS R
    ON FR.ID_Region = R.ID_Region
ORDER BY FR.Fecha;

-- Carga de feriados regionales extraordinarios

INSERT INTO dbo.Feriados_Regionales
(
    ID_Region,
    Fecha,
    Nombre_Feriado,
    Referencia_Legal
)
SELECT
    F.ID_Region,
    F.Fecha,
    F.Nombre_Feriado,
    F.Referencia_Legal
FROM
(
    VALUES
    (2, '20150810', N'San Lorenzo', N'Ley 20.859'),
    (2, '20160810', N'San Lorenzo', NULL),
    (2, '20170810', N'San Lorenzo', NULL),
    (2, '20230810', N'San Lorenzo', NULL),
    (4, '20170810', N'Día del Minero', NULL),
    (4, '20230810', N'Día del Minero', NULL),
    (5, '20170920', N'Fiesta de la Pampilla', N'Ley 21.036'),
    (5, '20230920', N'Fiesta de la Pampilla', N'Ley 21.609'),
    (3, '20230908', N'Fiesta de Ayquina', N'Ley 21.609')
) AS F
(
    ID_Region,
    Fecha,
    Nombre_Feriado,
    Referencia_Legal
)
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Feriados_Regionales AS FR
    WHERE FR.ID_Region = F.ID_Region
      AND FR.Fecha = F.Fecha
);

-- Resumen de feriados regionales

SELECT
    R.Nombre_Region,
    COUNT(*) AS Total_Feriados,
    MIN(FR.Fecha) AS Primera_Fecha,
    MAX(FR.Fecha) AS Ultima_Fecha
FROM dbo.Feriados_Regionales AS FR
INNER JOIN dbo.Regiones AS R
    ON FR.ID_Region = R.ID_Region
GROUP BY R.Nombre_Region
ORDER BY R.Nombre_Region;

-- Completar referencias legales pendientes

UPDATE FR
SET FR.Referencia_Legal = F.Referencia_Legal
FROM dbo.Feriados_Regionales AS FR
INNER JOIN
(
    VALUES
    (2, '20160810', N'Ley 20.941'),
    (2, '20170810', N'Ley 21.028'),
    (4, '20170810', N'Ley 21.029')
) AS F (ID_Region, Fecha, Referencia_Legal)
    ON FR.ID_Region = F.ID_Region
    AND FR.Fecha = F.Fecha;

    
-- Incorporar feriados regionales adicionales

INSERT INTO dbo.Feriados_Regionales
(
    ID_Region,
    Fecha,
    Nombre_Feriado,
    Referencia_Legal
)
SELECT
    F.ID_Region,
    F.Fecha,
    F.Nombre_Feriado,
    F.Referencia_Legal
FROM
(
    VALUES
    (5, '20160920', N'Fiesta de la Pampilla', 
        N'Ley 20.953'),
    (16, '20170921', N'Toma del Estrecho de Magallanes', 
        N'Ley 21.034'),
    (16, '20240921', N'Toma del Estrecho de Magallanes', 
        N'Ley 21.704')
) AS F 
(
    ID_Region,
    Fecha,
    Nombre_Feriado,
    Referencia_Legal
)
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Feriados_Regionales AS FR
    WHERE FR.ID_Region = F.ID_Region
      AND FR.Fecha = F.Fecha
);


-- Auditoría de registros y referencias legales

SELECT
    COUNT(*) AS Total_Feriados_Regionales,
    COUNT(DISTINCT ID_Region) AS Regiones_Con_Feriados,
    SUM(
        CASE 
            WHEN Referencia_Legal IS NULL THEN 1
            ELSE 0
        END
    ) AS Referencias_Pendientes
FROM dbo.Feriados_Regionales;


-- Completar referencias legales de 2023

UPDATE dbo.Feriados_Regionales
SET Referencia_Legal = N'Ley 21.598'
WHERE ID_Region IN (2, 4)
  AND Fecha = '20230810'
  AND Referencia_Legal IS NULL;


-- Validación de integridad

SELECT
    COUNT(*) AS Total_Feriados,
    COUNT(DISTINCT ID_Region) AS Total_Regiones,
    COUNT(*) - COUNT(Referencia_Legal)
        AS Referencias_Pendientes
FROM dbo.Feriados_Regionales;

-- Validar duplicidades

SELECT
    ID_Region,
    Fecha,
    COUNT(*) AS Cantidad
FROM dbo.Feriados_Regionales
GROUP BY ID_Region, Fecha
HAVING COUNT(*) > 1;

-- Validar fechas fuera del calendario

SELECT FR.*
FROM dbo.Feriados_Regionales AS FR
LEFT JOIN dbo.Calendario AS C
    ON FR.Fecha = C.Fecha
WHERE C.Fecha IS NULL;


-- Inspección de estructuras

EXEC sp_help 'dbo.Contratos';

EXEC sp_help 'dbo.Solicitudes_Vacaciones';

EXEC sp_help 'dbo.Absentismos';

EXEC sp_help 'dbo.Historial_Laboral';

-- Inspección de instalaciones

SELECT *
FROM dbo.Instalaciones
ORDER BY ID_Instalacion;

-- Verificación del catálogo de regiones

SELECT *
FROM dbo.Regiones
ORDER BY ID_Region;

-- Verificación de períodos laborales por contrato

SELECT TOP (30)
    H.ID_Historial,
    H.ID_Contrato,
    H.ID_Instalacion,
    H.Fecha_Desde,
    H.Fecha_Hasta,
    H.Motivo_Movimiento,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo
FROM dbo.Historial_Laboral AS H
INNER JOIN dbo.Contratos AS C
    ON H.ID_Contrato = C.ID_Contrato
ORDER BY
    H.ID_Contrato,
    H.Fecha_Desde;

-- Identificación de tipos de absentismo

SELECT *
FROM dbo.Tipos_Absentismo;


-- Conteo de registros antes de la carga

SELECT
    'Contratos' AS Tabla,
    COUNT(*) AS Total_Registros
FROM dbo.Contratos

UNION ALL

SELECT
    'Historial_Laboral',
    COUNT(*)
FROM dbo.Historial_Laboral

UNION ALL

SELECT
    'Solicitudes_Vacaciones',
    COUNT(*)
FROM dbo.Solicitudes_Vacaciones

UNION ALL

SELECT
    'Absentismos',
    COUNT(*)
FROM dbo.Absentismos;

-- Definir la regla de vacaciones por instalación
-- Clasificación del régimen de vacaciones por instalación

SELECT
    I.ID_Instalacion,
    I.Nombre_Instalacion,
    R.Nombre_Region,
    CASE
        WHEN I.ID_Region IN (15, 16) THEN 20
        ELSE 15
    END AS Dias_Vacaciones_Anuales,

    CAST(
        CASE
            WHEN I.ID_Region IN (15, 16) THEN 20.0 / 12
            ELSE 15.0 / 12
        END AS DECIMAL(10,4)
    ) AS Devengo_Mensual

FROM dbo.Instalaciones AS I
INNER JOIN dbo.Regiones AS R
    ON I.ID_Region = R.ID_Region
ORDER BY I.ID_Instalacion;

-- Construcción de la tabla temporal de devengo
-- Cálculo preliminar del devengo por contrato

DECLARE @Fecha_Corte DATE = '20261216';

DROP TABLE IF EXISTS #Devengo_Vacaciones;

;WITH Base AS
(
    SELECT
        ID_Contrato,
        ID_Colaborador,
        Fecha_Ingreso,
        Fecha_Termino_Efectivo,

        CASE
            WHEN Fecha_Termino_Efectivo IS NOT NULL
             AND Fecha_Termino_Efectivo < @Fecha_Corte
            THEN Fecha_Termino_Efectivo
            ELSE @Fecha_Corte
        END AS Fecha_Corte_Devengo

    FROM dbo.Contratos
    WHERE Fecha_Ingreso <= @Fecha_Corte
),

Antiguedad AS
(
    SELECT *,
        DATEDIFF(YEAR, Fecha_Ingreso, Fecha_Corte_Devengo)
        -
        CASE
            WHEN DATEADD(
                YEAR,
                DATEDIFF(YEAR, Fecha_Ingreso, Fecha_Corte_Devengo),
                Fecha_Ingreso
            ) > Fecha_Corte_Devengo
            THEN 1
            ELSE 0
        END AS Anios_Completos
    FROM Base
),

Periodos AS
(
    SELECT *,
        DATEADD(YEAR, Anios_Completos, Fecha_Ingreso)
            AS Ultimo_Aniversario,

        DATEADD(YEAR, Anios_Completos + 1, Fecha_Ingreso)
            AS Proximo_Aniversario
    FROM Antiguedad
)

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Ingreso,
    Fecha_Termino_Efectivo,
    Fecha_Corte_Devengo,

    DATEDIFF(DAY, Fecha_Ingreso, Fecha_Corte_Devengo)
        AS Dias_Antiguedad,

    Anios_Completos,

    15 AS Dias_Vacaciones_Anuales,

    CAST(
        Anios_Completos * 15.0
        +
        15.0 *
        DATEDIFF(DAY, Ultimo_Aniversario, Fecha_Corte_Devengo)
        /
        NULLIF(
            DATEDIFF(DAY, Ultimo_Aniversario, Proximo_Aniversario),
            0
        )
        AS DECIMAL(10,4)
    ) AS Dias_Devengados,

    CASE
        WHEN Anios_Completos >= 1 THEN 1
        ELSE 0
    END AS Cumple_Antiguedad_Vacaciones

INTO #Devengo_Vacaciones
FROM Periodos;

-- Inspección del devengo calculado

SELECT TOP (30) *
FROM #Devengo_Vacaciones
ORDER BY ID_Contrato;

-- Auditoría del devengo de vacaciones

SELECT
    COUNT(*) AS Contratos_Evaluados,

    SUM(Cumple_Antiguedad_Vacaciones)
        AS Contratos_Con_Antiguedad_Requerida,

    SUM(
        CASE
            WHEN Cumple_Antiguedad_Vacaciones = 0
            THEN 1 ELSE 0
        END
    ) AS Contratos_Con_Menos_De_Un_Anio,

    MIN(Dias_Devengados) AS Minimo_Devengado,
    MAX(Dias_Devengados) AS Maximo_Devengado,
    AVG(Dias_Devengados) AS Promedio_Devengado,

    SUM(
        CASE
            WHEN Dias_Devengados < 0 THEN 1
            ELSE 0
        END
    ) AS Devengos_Negativos

FROM #Devengo_Vacaciones;

-- Generar ciclos anuales por contrato
-- Generación de ciclos anuales de vacaciones

DROP TABLE IF EXISTS #Periodos_Vacaciones;

;WITH Ciclos AS
(
    SELECT
        ID_Contrato,
        ID_Colaborador,
        Fecha_Ingreso,
        Fecha_Corte_Devengo,
        1 AS Numero_Periodo,

        Fecha_Ingreso AS Fecha_Inicio_Periodo,

        DATEADD(YEAR, 1, Fecha_Ingreso)
            AS Fecha_Cumplimiento

    FROM #Devengo_Vacaciones
    WHERE Anios_Completos >= 1

    UNION ALL

    SELECT
        ID_Contrato,
        ID_Colaborador,
        Fecha_Ingreso,
        Fecha_Corte_Devengo,
        Numero_Periodo + 1,

        Fecha_Cumplimiento,

        DATEADD(
            YEAR,
            Numero_Periodo + 1,
            Fecha_Ingreso
        )

    FROM Ciclos
    WHERE DATEADD(
        YEAR,
        Numero_Periodo + 1,
        Fecha_Ingreso
    ) <= Fecha_Corte_Devengo
)

SELECT
    ID_Contrato,
    ID_Colaborador,
    Numero_Periodo,
    Fecha_Inicio_Periodo,
    Fecha_Cumplimiento,
    Fecha_Corte_Devengo,
    15 AS Dias_Generados

INTO #Periodos_Vacaciones
FROM Ciclos

OPTION (MAXRECURSION 100);

-- Visualizar los períodos generados
-- Inspección de períodos anuales

SELECT TOP (50) *
FROM #Periodos_Vacaciones
ORDER BY
    ID_Contrato,
    Numero_Periodo;

   
-- Auditoría de períodos generados

SELECT
    COUNT(*) AS Total_Periodos,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Con_Periodos,

    SUM(Dias_Generados)
        AS Total_Dias_Generados,

    SUM(
        CASE
            WHEN Fecha_Cumplimiento > Fecha_Corte_Devengo
            THEN 1
            ELSE 0
        END
    ) AS Periodos_Fuera_De_Vigencia

FROM #Periodos_Vacaciones;


-- Conciliación entre antigüedad y períodos

SELECT
    D.ID_Contrato,
    D.Anios_Completos,
    COUNT(P.Numero_Periodo) AS Periodos_Generados

FROM #Devengo_Vacaciones AS D

LEFT JOIN #Periodos_Vacaciones AS P
    ON D.ID_Contrato = P.ID_Contrato

GROUP BY
    D.ID_Contrato,
    D.Anios_Completos

HAVING
    D.Anios_Completos <> COUNT(P.Numero_Periodo);

-- Generación de parámetros aleatorios
-- Generación de parámetros para solicitudes de vacaciones

DROP TABLE IF EXISTS #Parametros_Vacaciones;

SELECT
    P.ID_Contrato,
    P.ID_Colaborador,
    P.Numero_Periodo,
    P.Fecha_Cumplimiento,
    P.Fecha_Corte_Devengo,
    P.Dias_Generados,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT)) % 100
        AS Probabilidad_Uso,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT)) % 100
        AS Preferencia_Temporada,

    10 + ABS(CAST(CHECKSUM(NEWID()) AS BIGINT)) % 6
        AS Dias_Habiles_Solicitados,

    15 + ABS(CAST(CHECKSUM(NEWID()) AS BIGINT)) % 16
        AS Dias_Anticipacion

INTO #Parametros_Vacaciones

FROM #Periodos_Vacaciones AS P;

-- Clasificación de preferencias de vacaciones
-- Probabilidad de utilización por ciclo: 80%

DROP TABLE IF EXISTS #Candidatos_Vacaciones;

SELECT
    *,
    CASE
        WHEN Preferencia_Temporada < 50
            THEN N'Verano'

        WHEN Preferencia_Temporada < 70
            THEN N'Fiestas Patrias'

        ELSE N'Otros meses'

    END AS Temporada_Preferida

INTO #Candidatos_Vacaciones

FROM #Parametros_Vacaciones
WHERE Probabilidad_Uso < 80;

-- Inspección de candidatos a vacaciones

SELECT TOP (50) *
FROM #Candidatos_Vacaciones
ORDER BY
    ID_Contrato,
    Numero_Periodo;


-- Distribución de solicitudes potenciales

SELECT
    Temporada_Preferida,

    COUNT(*) AS Total_Solicitudes_Potenciales,

    SUM(Dias_Habiles_Solicitados)
        AS Total_Dias_Solicitados,

    AVG(CAST(Dias_Habiles_Solicitados AS DECIMAL(10,2)))
        AS Promedio_Dias,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS Porcentaje

FROM #Candidatos_Vacaciones

GROUP BY Temporada_Preferida

ORDER BY Total_Solicitudes_Potenciales DESC;


-- Determinar ventanas disponibles para vacaciones

DROP TABLE IF EXISTS #Ventanas_Vacaciones;

SELECT
    V.*,

    V.Fecha_Cumplimiento AS Fecha_Minima,

    CASE
        WHEN DATEADD(YEAR, 1, V.Fecha_Cumplimiento)
             > V.Fecha_Corte_Devengo
        THEN V.Fecha_Corte_Devengo

        ELSE DATEADD(
            DAY, -1,
            DATEADD(YEAR, 1, V.Fecha_Cumplimiento)
        )
    END AS Fecha_Maxima

INTO #Ventanas_Vacaciones

FROM #Candidatos_Vacaciones AS V;

-- Generar las fechas hábiles disponibles
-- Identificar días hábiles disponibles por ciclo

DROP TABLE IF EXISTS #Dias_Disponibles_Vacaciones;

SELECT
    V.ID_Contrato,
    V.Numero_Periodo,
    C.Fecha,
    V.Dias_Habiles_Solicitados,
    V.Dias_Anticipacion,
    V.Temporada_Preferida

INTO #Dias_Disponibles_Vacaciones

FROM #Ventanas_Vacaciones AS V

INNER JOIN dbo.Calendario AS C
    ON C.Fecha BETWEEN V.Fecha_Minima
                   AND V.Fecha_Maxima

WHERE C.Es_Dia_Habil = 1

AND EXISTS
(
    SELECT 1
    FROM dbo.Historial_Laboral AS H

    INNER JOIN dbo.Instalaciones AS I
        ON H.ID_Instalacion = I.ID_Instalacion

    WHERE H.ID_Contrato = V.ID_Contrato
      AND C.Fecha >= H.Fecha_Desde
      AND (
          H.Fecha_Hasta IS NULL
          OR C.Fecha <= H.Fecha_Hasta
      )

      AND NOT EXISTS
      (
          SELECT 1
          FROM dbo.Feriados_Regionales AS FR
          WHERE FR.ID_Region = I.ID_Region
            AND FR.Fecha = C.Fecha
      )
);

-- Construir los posibles períodos de descanso
-- Determinar fechas posibles de inicio y término

DROP TABLE IF EXISTS #Opciones_Vacaciones;

;WITH Bloques AS
(
    SELECT
        ID_Contrato,
        Numero_Periodo,

        Fecha AS Fecha_Inicio,

        LEAD(
            Fecha,
            Dias_Habiles_Solicitados - 1
        ) OVER
        (
            PARTITION BY ID_Contrato, Numero_Periodo
            ORDER BY Fecha
        ) AS Fecha_Fin,

        Dias_Habiles_Solicitados,
        Dias_Anticipacion,
        Temporada_Preferida,

        CASE
            WHEN MONTH(Fecha) IN (12, 1, 2)
                THEN N'Verano'

            WHEN MONTH(Fecha) = 9
                THEN N'Fiestas Patrias'

            ELSE N'Otros meses'
        END AS Temporada_Real

    FROM #Dias_Disponibles_Vacaciones
)

SELECT *
INTO #Opciones_Vacaciones
FROM Bloques
WHERE Fecha_Fin IS NOT NULL;


-- Seleccionar una solicitud por ciclo

DROP TABLE IF EXISTS #Vacaciones_Simuladas;

;WITH Seleccion AS
(
    SELECT
        *,

        ROW_NUMBER() OVER
        (
            PARTITION BY ID_Contrato, Numero_Periodo

            ORDER BY
                CASE
                    WHEN Temporada_Real = Temporada_Preferida
                    THEN 0
                    ELSE 1
                END,

                NEWID()
        ) AS Orden_Seleccion

    FROM #Opciones_Vacaciones
)

SELECT
    ID_Contrato,
    Numero_Periodo,

    DATEADD(DAY, -Dias_Anticipacion, Fecha_Inicio)
        AS Fecha_Solicitud,

    Fecha_Inicio,
    Fecha_Fin,

    DATEDIFF(DAY, Fecha_Inicio, Fecha_Fin) + 1
        AS Dias_Corridos,

    Dias_Habiles_Solicitados,
    Temporada_Preferida,
    Temporada_Real,

    CAST(1 AS BIT) AS Es_Planificado,

    N'Automático' AS Origen_Registro

INTO #Vacaciones_Simuladas

FROM Seleccion
WHERE Orden_Seleccion = 1;


-- Inspeccionar vacaciones simuladas

SELECT TOP (50) *
FROM #Vacaciones_Simuladas
ORDER BY ID_Contrato, Fecha_Inicio;

-- Resumen de solicitudes generadas

SELECT
    COUNT(*) AS Total_Solicitudes,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Con_Vacaciones,

    SUM(Dias_Habiles_Solicitados)
        AS Total_Dias_Habiles,

    SUM(Dias_Corridos)
        AS Total_Dias_Corridos,

    SUM(
        CASE
            WHEN Temporada_Preferida = Temporada_Real
            THEN 1 ELSE 0
        END
    ) AS Coincidencias_Temporada

FROM #Vacaciones_Simuladas;

-- Distribución real por temporada

SELECT
    Temporada_Real,
    COUNT(*) AS Total_Solicitudes
FROM #Vacaciones_Simuladas
GROUP BY Temporada_Real
ORDER BY Total_Solicitudes DESC;

-- Validar fechas y vigencia contractual
-- Validación de fechas y vigencia contractual

SELECT
    V.*,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo

FROM #Vacaciones_Simuladas AS V

INNER JOIN dbo.Contratos AS C
    ON V.ID_Contrato = C.ID_Contrato

INNER JOIN #Periodos_Vacaciones AS P
    ON V.ID_Contrato = P.ID_Contrato
    AND V.Numero_Periodo = P.Numero_Periodo

WHERE V.Fecha_Solicitud < C.Fecha_Ingreso

   OR V.Fecha_Solicitud > V.Fecha_Inicio

   OR V.Fecha_Inicio < P.Fecha_Cumplimiento

   OR V.Fecha_Fin < V.Fecha_Inicio

   OR V.Fecha_Fin > P.Fecha_Corte_Devengo

   OR V.Fecha_Fin >= DATEADD(
        YEAR,
        V.Numero_Periodo + 1,
        C.Fecha_Ingreso
   )

   OR DATEDIFF(
        DAY, V.Fecha_Solicitud, V.Fecha_Inicio
   ) NOT BETWEEN 15 AND 30

   OR V.Dias_Habiles_Solicitados NOT BETWEEN 10 AND 15;

-- Validar superposición de vacaciones
-- Detección de vacaciones superpuestas

SELECT
    V1.ID_Contrato,

    V1.Numero_Periodo AS Periodo_1,
    V1.Fecha_Inicio AS Inicio_1,
    V1.Fecha_Fin AS Fin_1,

    V2.Numero_Periodo AS Periodo_2,
    V2.Fecha_Inicio AS Inicio_2,
    V2.Fecha_Fin AS Fin_2

FROM #Vacaciones_Simuladas AS V1

INNER JOIN #Vacaciones_Simuladas AS V2
    ON V1.ID_Contrato = V2.ID_Contrato

    AND V1.Numero_Periodo < V2.Numero_Periodo

    AND V1.Fecha_Inicio <= V2.Fecha_Fin

    AND V2.Fecha_Inicio <= V1.Fecha_Fin;


-- Auditoría de días hábiles y cobertura laboral

;WITH Detalle AS
(
    SELECT
        V.ID_Contrato,
        V.Numero_Periodo,
        V.Fecha_Inicio,
        V.Fecha_Fin,
        V.Dias_Habiles_Solicitados,

        C.Fecha,

        H.Cantidad_Periodos,

        CASE
            WHEN C.Es_Dia_Habil = 1
             AND H.Cantidad_Periodos = 1
             AND FR.Fecha IS NULL
            THEN 1
            ELSE 0
        END AS Dia_Consumido

    FROM #Vacaciones_Simuladas AS V

    LEFT JOIN dbo.Calendario AS C
        ON C.Fecha BETWEEN V.Fecha_Inicio
                       AND V.Fecha_Fin

    OUTER APPLY
    (
        SELECT
            COUNT(*) AS Cantidad_Periodos,
            MAX(I.ID_Region) AS ID_Region

        FROM dbo.Historial_Laboral AS HL

        INNER JOIN dbo.Instalaciones AS I
            ON HL.ID_Instalacion = I.ID_Instalacion

        WHERE HL.ID_Contrato = V.ID_Contrato

          AND C.Fecha >= HL.Fecha_Desde

          AND (
              HL.Fecha_Hasta IS NULL
              OR C.Fecha <= HL.Fecha_Hasta
          )
    ) AS H

    OUTER APPLY
    (
        SELECT TOP (1)
            F.Fecha

        FROM dbo.Feriados_Regionales AS F

        WHERE F.ID_Region = H.ID_Region
          AND F.Fecha = C.Fecha
    ) AS FR
)

SELECT
    ID_Contrato,
    Numero_Periodo,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles_Solicitados,

    SUM(Dia_Consumido) AS Dias_Habiles_Recalculados,

    COUNT(Fecha) AS Dias_Calendario,

    SUM(
        CASE
            WHEN Cantidad_Periodos <> 1 THEN 1
            ELSE 0
        END
    ) AS Dias_Con_Error_Historial

FROM Detalle

GROUP BY
    ID_Contrato,
    Numero_Periodo,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles_Solicitados

HAVING SUM(Dia_Consumido) <> Dias_Habiles_Solicitados

    OR COUNT(Fecha) <>
        DATEDIFF(DAY, Fecha_Inicio, Fecha_Fin) + 1

    OR SUM(
        CASE
            WHEN Cantidad_Periodos <> 1 THEN 1
            ELSE 0
        END
    ) > 0;


-- Validación de saldo acumulado por contrato

;WITH Consumo AS
(
    SELECT
        ID_Contrato,
        Numero_Periodo,
        Fecha_Inicio,
        Fecha_Fin,
        Dias_Habiles_Solicitados,

        Numero_Periodo * 15 AS Dias_Generados,

        SUM(Dias_Habiles_Solicitados) OVER
        (
            PARTITION BY ID_Contrato

            ORDER BY Fecha_Inicio, Numero_Periodo

            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW

        ) AS Consumo_Acumulado

    FROM #Vacaciones_Simuladas
)

SELECT
    *,
    Dias_Generados - Consumo_Acumulado
        AS Saldo_Restante

FROM Consumo

WHERE Consumo_Acumulado > Dias_Generados;

-- Carga definitiva de solicitudes de vacaciones

INSERT INTO dbo.Solicitudes_Vacaciones
(
    ID_Contrato,
    Fecha_Solicitud,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles_Solicitados,
    Es_Planificado,
    Origen_Registro
)
SELECT
    V.ID_Contrato,
    V.Fecha_Solicitud,
    V.Fecha_Inicio,
    V.Fecha_Fin,
    V.Dias_Habiles_Solicitados,
    V.Es_Planificado,
    V.Origen_Registro

FROM #Vacaciones_Simuladas AS V

WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Solicitudes_Vacaciones AS SV
    WHERE SV.ID_Contrato = V.ID_Contrato
      AND SV.Fecha_Inicio = V.Fecha_Inicio
      AND SV.Fecha_Fin = V.Fecha_Fin
);

SELECT @@ROWCOUNT AS Solicitudes_Insertadas;

-- Inspección de la tabla permanente
-- Verificar solicitudes almacenadas

SELECT TOP (50) *
FROM dbo.Solicitudes_Vacaciones
ORDER BY ID_Contrato, Fecha_Inicio;

-- Conciliación individual de registros
-- Detectar diferencias entre registros

SELECT
    ID_Contrato,
    Fecha_Solicitud,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles_Solicitados,
    Es_Planificado,
    Origen_Registro
FROM #Vacaciones_Simuladas

EXCEPT

SELECT
    ID_Contrato,
    Fecha_Solicitud,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles_Solicitados,
    Es_Planificado,
    Origen_Registro
FROM dbo.Solicitudes_Vacaciones;

-- Insertar vacaciones en Absentismos
-- Carga inicial de vacaciones como absentismos

INSERT INTO dbo.Absentismos
(
    ID_Contrato,
    ID_Tipo_Absentismo,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles,
    Horas_Absentismo,
    Es_Planificado,
    Origen_Registro,
    ID_Solicitud_Vacaciones
)
SELECT
    SV.ID_Contrato,
    TA.ID_Tipo_Absentismo,
    SV.Fecha_Inicio,
    SV.Fecha_Fin,
    SV.Dias_Habiles_Solicitados,
    NULL,
    SV.Es_Planificado,
    SV.Origen_Registro,
    SV.ID_Solicitud_Vacaciones

FROM dbo.Solicitudes_Vacaciones AS SV

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON TA.Codigo_Absentismo = 'VAC'

WHERE SV.Fecha_Fin <= '20261216'

AND NOT EXISTS
(
    SELECT 1
    FROM dbo.Absentismos AS A
    WHERE A.ID_Solicitud_Vacaciones =
          SV.ID_Solicitud_Vacaciones
);

SELECT @@ROWCOUNT AS Absentismos_Insertados;

-- Inspección de los absentismos registrados
-- Inspección de vacaciones registradas

SELECT TOP (50)
    A.ID_Absentismo,
    A.ID_Contrato,
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo,
    A.Fecha_Inicio,
    A.Fecha_Fin,
    A.Dias_Corridos,
    A.Dias_Habiles,
    A.Horas_Absentismo,
    A.Es_Planificado,
    A.Origen_Registro,
    A.ID_Solicitud_Vacaciones

FROM dbo.Absentismos AS A

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo =
       TA.ID_Tipo_Absentismo

ORDER BY A.ID_Contrato, A.Fecha_Inicio;

-- Conciliación entre solicitudes y absentismos
-- Conciliación de vacaciones

SELECT
    N'Solicitudes' AS Origen,
    COUNT(*) AS Total_Registros,
    COUNT(DISTINCT ID_Contrato) AS Contratos,
    SUM(Dias_Habiles_Solicitados) AS Dias_Habiles,
    SUM(Dias_Corridos) AS Dias_Corridos

FROM dbo.Solicitudes_Vacaciones

UNION ALL

SELECT
    N'Absentismos',
    COUNT(*),
    COUNT(DISTINCT A.ID_Contrato),
    SUM(A.Dias_Habiles),
    SUM(A.Dias_Corridos)

FROM dbo.Absentismos AS A

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo =
       TA.ID_Tipo_Absentismo

WHERE TA.Codigo_Absentismo = 'VAC';

-- Validación de trazabilidad
-- Detectar diferencias entre solicitud y disfrute

SELECT
    SV.ID_Solicitud_Vacaciones,
    SV.ID_Contrato,
    SV.Fecha_Inicio,
    SV.Fecha_Fin,
    SV.Dias_Habiles_Solicitados,
    A.ID_Absentismo,
    A.Dias_Habiles

FROM dbo.Solicitudes_Vacaciones AS SV

LEFT JOIN dbo.Absentismos AS A
    ON SV.ID_Solicitud_Vacaciones =
       A.ID_Solicitud_Vacaciones

WHERE A.ID_Absentismo IS NULL

   OR SV.ID_Contrato <> A.ID_Contrato

   OR SV.Fecha_Inicio <> A.Fecha_Inicio

   OR SV.Fecha_Fin <> A.Fecha_Fin

   OR A.Dias_Habiles IS NULL

   OR SV.Dias_Habiles_Solicitados <>
      A.Dias_Habiles

   OR A.ID_Tipo_Absentismo <> 1;

-- Validar duplicidad inicial por solicitud

SELECT
    ID_Solicitud_Vacaciones,
    COUNT(*) AS Cantidad
FROM dbo.Absentismos
WHERE ID_Solicitud_Vacaciones IS NOT NULL
GROUP BY ID_Solicitud_Vacaciones
HAVING COUNT(*) > 1;

-- Generar períodos de exposición laboral
-- Generación de períodos de exposición para licencias

DROP TABLE IF EXISTS #Exposicion_Licencias;

;WITH Anios AS
(
    SELECT DISTINCT Anio
    FROM dbo.Calendario
    WHERE Anio <= 2026
),

Periodos AS
(
    SELECT
        D.ID_Contrato,
        D.ID_Colaborador,
        A.Anio,

        CASE
            WHEN D.Fecha_Ingreso >
                 DATEFROMPARTS(A.Anio, 1, 1)
            THEN D.Fecha_Ingreso
            ELSE DATEFROMPARTS(A.Anio, 1, 1)
        END AS Fecha_Desde,

        CASE
            WHEN D.Fecha_Corte_Devengo <
                 DATEFROMPARTS(A.Anio, 12, 31)
            THEN D.Fecha_Corte_Devengo
            ELSE DATEFROMPARTS(A.Anio, 12, 31)
        END AS Fecha_Hasta

    FROM #Devengo_Vacaciones AS D

    INNER JOIN Anios AS A
        ON A.Anio BETWEEN YEAR(D.Fecha_Ingreso)
                      AND YEAR(D.Fecha_Corte_Devengo)
)

SELECT
    *,
    DATEDIFF(DAY, Fecha_Desde, Fecha_Hasta) + 1
        AS Dias_Exposicion

INTO #Exposicion_Licencias

FROM Periodos
WHERE Fecha_Desde <= Fecha_Hasta;

-- Inspeccionar los períodos generados
-- Inspección de exposición laboral

SELECT TOP (50) *
FROM #Exposicion_Licencias
ORDER BY ID_Contrato, Anio;

-- Validar la exposición por año
-- Resumen anual de exposición laboral

SELECT
    Anio,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Expuestos,

    COUNT(DISTINCT ID_Colaborador)
        AS Colaboradores_Expuestos,

    SUM(Dias_Exposicion)
        AS Total_Dias_Exposicion,

    MIN(Dias_Exposicion)
        AS Minimo_Dias,

    MAX(Dias_Exposicion)
        AS Maximo_Dias

FROM #Exposicion_Licencias

GROUP BY Anio
ORDER BY Anio;

-- Validación de inconsistencias
-- Auditoría de períodos de exposición

SELECT *
FROM #Exposicion_Licencias
WHERE Fecha_Desde > Fecha_Hasta
   OR Dias_Exposicion NOT BETWEEN 1 AND 366
   OR YEAR(Fecha_Desde) <> Anio
   OR YEAR(Fecha_Hasta) <> Anio
   OR Fecha_Hasta > '20261216';

-- Generar probabilidades ajustadas por exposición
-- Generación de parámetros aleatorios para licencias

DROP TABLE IF EXISTS #Parametros_Licencias;

SELECT
    E.*,

    CAST(
        45.0 * E.Dias_Exposicion /
        DATEDIFF(
            DAY,
            DATEFROMPARTS(E.Anio, 1, 1),
            DATEFROMPARTS(E.Anio + 1, 1, 1)
        )
        AS DECIMAL(10,4)
    ) AS Probabilidad_Licencia,

    (
        ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 10000
    ) / 100.0 AS Valor_Aleatorio,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 100 AS Probabilidad_Recurrencia

INTO #Parametros_Licencias

FROM #Exposicion_Licencias AS E;


-- Selección de contratos con licencias médicas

DROP TABLE IF EXISTS #Contratos_Con_Licencias;

SELECT
    *,

    CASE
        WHEN Probabilidad_Recurrencia < 65 THEN 1
        WHEN Probabilidad_Recurrencia < 90 THEN 2
        WHEN Probabilidad_Recurrencia < 97 THEN 3
        ELSE 4
    END AS Cantidad_Licencias

INTO #Contratos_Con_Licencias

FROM #Parametros_Licencias

WHERE Valor_Aleatorio < Probabilidad_Licencia;


-- Generación de eventos individuales

DROP TABLE IF EXISTS #Eventos_Licencias;

SELECT
    L.ID_Contrato,
    L.ID_Colaborador,
    L.Anio,
    L.Fecha_Desde,
    L.Fecha_Hasta,
    L.Dias_Exposicion,

    N.Numero_Licencia,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 100 AS Probabilidad_Tipo,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 100 AS Probabilidad_Duracion,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 100 AS Probabilidad_Temporada,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Semilla_Duracion

INTO #Eventos_Licencias

FROM #Contratos_Con_Licencias AS L

CROSS APPLY
(
    VALUES (1), (2), (3), (4)
) AS N (Numero_Licencia)

WHERE N.Numero_Licencia <= L.Cantidad_Licencias;


-- Clasificación de licencias médicas simuladas

DROP TABLE IF EXISTS #Licencias_Candidatas;

SELECT
    *,

    CASE
        WHEN Probabilidad_Tipo < 92 THEN 'LMC'
        ELSE 'LML'
    END AS Codigo_Absentismo,

    CASE
        WHEN Probabilidad_Duracion < 30
            THEN 1 + Semilla_Duracion % 3

        WHEN Probabilidad_Duracion < 60
            THEN 4 + Semilla_Duracion % 4

        WHEN Probabilidad_Duracion < 85
            THEN 8 + Semilla_Duracion % 8

        WHEN Probabilidad_Duracion < 95
            THEN 16 + Semilla_Duracion % 15

        ELSE 31 + Semilla_Duracion % 60
    END AS Dias_Corridos_Licencia,

    CASE
        WHEN Probabilidad_Tipo < 92
         AND Probabilidad_Temporada < 50
            THEN N'Invierno'

        ELSE N'Sin preferencia'
    END AS Temporada_Preferida

INTO #Licencias_Candidatas

FROM #Eventos_Licencias;


-- Inspección de licencias potenciales

SELECT TOP (50) *
FROM #Licencias_Candidatas
ORDER BY ID_Contrato, Anio, Numero_Licencia;

-- Resumen por tipo de licencia

SELECT
    Codigo_Absentismo,
    COUNT(*) AS Total_Licencias,

    COUNT(DISTINCT ID_Colaborador)
        AS Colaboradores,

    SUM(Dias_Corridos_Licencia)
        AS Total_Dias,

    MIN(Dias_Corridos_Licencia)
        AS Duracion_Minima,

    MAX(Dias_Corridos_Licencia)
        AS Duracion_Maxima,

    AVG(CAST(Dias_Corridos_Licencia AS DECIMAL(10,2)))
        AS Promedio_Dias,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS Porcentaje

FROM #Licencias_Candidatas

GROUP BY Codigo_Absentismo;

-- Conciliación de cantidad de eventos

SELECT
    (
        SELECT SUM(Cantidad_Licencias)
        FROM #Contratos_Con_Licencias
    ) AS Eventos_Esperados,

    (
        SELECT COUNT(*)
        FROM #Licencias_Candidatas
    ) AS Eventos_Generados;

-- Generar posibles fechas de inicio y término
-- Generación de opciones de fechas para licencias

DROP TABLE IF EXISTS #Opciones_Licencias;

SELECT
    L.ID_Contrato,
    L.ID_Colaborador,
    L.Anio,
    L.Numero_Licencia,
    L.Codigo_Absentismo,
    L.Dias_Corridos_Licencia,
    L.Temporada_Preferida,

    C.Fecha AS Fecha_Inicio,

    DATEADD(
        DAY,
        CONVERT(INT, L.Dias_Corridos_Licencia) - 1,
        C.Fecha
    ) AS Fecha_Fin,

    CASE
        WHEN MONTH(C.Fecha) IN (6, 7, 8)
            THEN N'Invierno'
        ELSE N'Otros meses'
    END AS Temporada_Real

INTO #Opciones_Licencias

FROM #Licencias_Candidatas AS L

INNER JOIN dbo.Calendario AS C
    ON C.Fecha BETWEEN L.Fecha_Desde
                   AND L.Fecha_Hasta

WHERE DATEADD(
    DAY,
    CONVERT(INT, L.Dias_Corridos_Licencia) - 1,
    C.Fecha
) <= L.Fecha_Hasta;

-- Selección secuencial de licencias sin superposición

DROP TABLE IF EXISTS #Licencias_Simuladas;

SELECT TOP (0) *
INTO #Licencias_Simuladas
FROM #Opciones_Licencias;

DECLARE @Numero_Licencia INT = 1;

WHILE @Numero_Licencia <= 4
BEGIN

    ;WITH Opciones_Validas AS
    (
        SELECT O.*,

            ROW_NUMBER() OVER
            (
                PARTITION BY
                    O.ID_Contrato,
                    O.Anio,
                    O.Numero_Licencia

                ORDER BY
                    CASE
                        WHEN O.Temporada_Preferida =
                             N'Sin preferencia'
                            THEN 0

                        WHEN O.Temporada_Preferida =
                             O.Temporada_Real
                            THEN 0

                        ELSE 1
                    END,

                    NEWID()

            ) AS Orden_Seleccion

        FROM #Opciones_Licencias AS O

        WHERE O.Numero_Licencia = @Numero_Licencia

        AND NOT EXISTS
        (
            SELECT 1
            FROM #Licencias_Simuladas AS S

            WHERE S.ID_Contrato = O.ID_Contrato

              AND O.Fecha_Inicio <= S.Fecha_Fin
              AND S.Fecha_Inicio <= O.Fecha_Fin
        )
    )

    INSERT INTO #Licencias_Simuladas
    (
        ID_Contrato,
        ID_Colaborador,
        Anio,
        Numero_Licencia,
        Codigo_Absentismo,
        Dias_Corridos_Licencia,
        Temporada_Preferida,
        Fecha_Inicio,
        Fecha_Fin,
        Temporada_Real
    )

    SELECT
        ID_Contrato,
        ID_Colaborador,
        Anio,
        Numero_Licencia,
        Codigo_Absentismo,
        Dias_Corridos_Licencia,
        Temporada_Preferida,
        Fecha_Inicio,
        Fecha_Fin,
        Temporada_Real

    FROM Opciones_Validas
    WHERE Orden_Seleccion = 1;

    SET @Numero_Licencia = @Numero_Licencia + 1;

END;


-- Inspección de licencias con fechas asignadas

SELECT TOP (50) *
FROM #Licencias_Simuladas
ORDER BY ID_Contrato, Fecha_Inicio;

-- Resumen por tipo de licencia

SELECT
    Codigo_Absentismo,
    COUNT(*) AS Total_Licencias,
    COUNT(DISTINCT ID_Colaborador) AS Colaboradores,
    SUM(Dias_Corridos_Licencia) AS Total_Dias,
    MIN(Dias_Corridos_Licencia) AS Duracion_Minima,
    MAX(Dias_Corridos_Licencia) AS Duracion_Maxima
FROM #Licencias_Simuladas
GROUP BY Codigo_Absentismo;

-- Conciliación de eventos

SELECT
    (SELECT COUNT(*)
     FROM #Licencias_Candidatas)
        AS Licencias_Potenciales,

    (SELECT COUNT(*)
     FROM #Licencias_Simuladas)
        AS Licencias_Asignadas,

    (SELECT COUNT(*)
     FROM #Licencias_Candidatas)
    -
    (SELECT COUNT(*)
     FROM #Licencias_Simuladas)
        AS Licencias_Sin_Disponibilidad;

       
-- Identificación de licencias coincidentes con vacaciones

SELECT
    L.ID_Contrato,
    L.Anio,
    L.Numero_Licencia,
    L.Codigo_Absentismo,

    L.Fecha_Inicio AS Inicio_Licencia,
    L.Fecha_Fin AS Fin_Licencia,

    A.ID_Absentismo,
    A.ID_Solicitud_Vacaciones,

    A.Fecha_Inicio AS Inicio_Vacaciones,
    A.Fecha_Fin AS Fin_Vacaciones,

    A.Dias_Habiles AS Dias_Habiles_Vacaciones

FROM #Licencias_Simuladas AS L

INNER JOIN dbo.Absentismos AS A
    ON L.ID_Contrato = A.ID_Contrato

    AND L.Fecha_Inicio <= A.Fecha_Fin
    AND A.Fecha_Inicio <= L.Fecha_Fin

WHERE A.ID_Tipo_Absentismo = 1

ORDER BY L.ID_Contrato, L.Fecha_Inicio;

-- Auditoría de licencias médicas
-- Auditoría de fechas y duración de licencias

SELECT
    L.*,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo

FROM #Licencias_Simuladas AS L

INNER JOIN dbo.Contratos AS C
    ON L.ID_Contrato = C.ID_Contrato

WHERE L.Fecha_Inicio < C.Fecha_Ingreso

   OR L.Fecha_Fin < L.Fecha_Inicio

   OR L.Fecha_Fin > '20261216'

   OR (
       C.Fecha_Termino_Efectivo IS NOT NULL
       AND L.Fecha_Fin > C.Fecha_Termino_Efectivo
   )

   OR DATEDIFF(
       DAY, L.Fecha_Inicio, L.Fecha_Fin
   ) + 1 <> L.Dias_Corridos_Licencia

   OR L.Dias_Corridos_Licencia NOT BETWEEN 1 AND 90

   OR L.Codigo_Absentismo NOT IN ('LMC', 'LML');

-- Validar superposición entre licencias
-- Detección de licencias médicas superpuestas

SELECT
    L1.ID_Colaborador,

    L1.ID_Contrato AS Contrato_1,
    L1.Codigo_Absentismo AS Tipo_1,
    L1.Fecha_Inicio AS Inicio_1,
    L1.Fecha_Fin AS Fin_1,

    L2.ID_Contrato AS Contrato_2,
    L2.Codigo_Absentismo AS Tipo_2,
    L2.Fecha_Inicio AS Inicio_2,
    L2.Fecha_Fin AS Fin_2

FROM #Licencias_Simuladas AS L1

INNER JOIN #Licencias_Simuladas AS L2
    ON L1.ID_Colaborador = L2.ID_Colaborador

    AND
    (
        L1.ID_Contrato < L2.ID_Contrato

        OR (
            L1.ID_Contrato = L2.ID_Contrato
            AND L1.Anio < L2.Anio
        )

        OR (
            L1.ID_Contrato = L2.ID_Contrato
            AND L1.Anio = L2.Anio
            AND L1.Numero_Licencia < L2.Numero_Licencia
        )
    )

    AND L1.Fecha_Inicio <= L2.Fecha_Fin
    AND L2.Fecha_Inicio <= L1.Fecha_Fin;

-- Identificar las vacaciones afectadas
-- Identificación de vacaciones afectadas por licencias

DROP TABLE IF EXISTS #Cruces_Vacaciones_Licencias;

SELECT
    A.ID_Absentismo,
    A.ID_Solicitud_Vacaciones,
    A.ID_Contrato,

    A.Fecha_Inicio AS Inicio_Vacaciones,
    A.Fecha_Fin AS Fin_Vacaciones,
    A.Dias_Habiles AS Dias_Habiles_Originales,

    L.Anio,
    L.Numero_Licencia,
    L.Codigo_Absentismo,
    L.Fecha_Inicio AS Inicio_Licencia,
    L.Fecha_Fin AS Fin_Licencia,

    CASE
        WHEN L.Fecha_Inicio > A.Fecha_Inicio
        THEN L.Fecha_Inicio
        ELSE A.Fecha_Inicio
    END AS Inicio_Coincidencia,

    CASE
        WHEN L.Fecha_Fin < A.Fecha_Fin
        THEN L.Fecha_Fin
        ELSE A.Fecha_Fin
    END AS Fin_Coincidencia

INTO #Cruces_Vacaciones_Licencias

FROM dbo.Absentismos AS A

INNER JOIN #Licencias_Simuladas AS L
    ON A.ID_Contrato = L.ID_Contrato

    AND A.Fecha_Inicio <= L.Fecha_Fin
    AND L.Fecha_Inicio <= A.Fecha_Fin

WHERE A.ID_Tipo_Absentismo = 1;


-- Clasificación de interrupciones de vacaciones

SELECT
    *,
    CASE
        WHEN Inicio_Licencia <= Inicio_Vacaciones
         AND Fin_Licencia >= Fin_Vacaciones
            THEN N'Cobertura total'

        WHEN Inicio_Licencia <= Inicio_Vacaciones
            THEN N'Coincidencia al inicio'

        WHEN Fin_Licencia >= Fin_Vacaciones
            THEN N'Coincidencia al final'

        ELSE N'Interrupción intermedia'

    END AS Tipo_Coincidencia

FROM #Cruces_Vacaciones_Licencias

ORDER BY ID_Contrato, Inicio_Coincidencia;

-- Resumen de solicitudes afectadas
-- Resumen de coincidencias

SELECT
    COUNT(*) AS Total_Cruces,

    COUNT(DISTINCT ID_Solicitud_Vacaciones)
        AS Solicitudes_Afectadas,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Afectados

FROM #Cruces_Vacaciones_Licencias;

-- Solicitudes con múltiples interrupciones

SELECT
    ID_Solicitud_Vacaciones,
    ID_Contrato,
    COUNT(*) AS Total_Interrupciones

FROM #Cruces_Vacaciones_Licencias

GROUP BY
    ID_Solicitud_Vacaciones,
    ID_Contrato

HAVING COUNT(*) > 1;

-- Regularización de vacaciones interrumpidas
-- Descomposición diaria de vacaciones afectadas

DROP TABLE IF EXISTS #Vacaciones_Diarias;

SELECT
    SV.ID_Solicitud_Vacaciones,
    SV.ID_Contrato,
    C.Fecha,
    I.ID_Region,

    CASE
        WHEN C.Es_Dia_Habil = 1
         AND NOT EXISTS
         (
             SELECT 1
             FROM dbo.Feriados_Regionales AS FR
             WHERE FR.ID_Region = I.ID_Region
               AND FR.Fecha = C.Fecha
         )
        THEN 1
        ELSE 0
    END AS Es_Dia_Habil_Vacaciones,

    CASE
        WHEN EXISTS
        (
            SELECT 1
            FROM #Licencias_Simuladas AS L
            WHERE L.ID_Contrato = SV.ID_Contrato
              AND C.Fecha BETWEEN L.Fecha_Inicio
                              AND L.Fecha_Fin
        )
        THEN 1
        ELSE 0
    END AS Cubierto_Por_Licencia

INTO #Vacaciones_Diarias

FROM dbo.Solicitudes_Vacaciones AS SV

INNER JOIN dbo.Calendario AS C
    ON C.Fecha BETWEEN SV.Fecha_Inicio
                   AND SV.Fecha_Fin

INNER JOIN dbo.Historial_Laboral AS H
    ON H.ID_Contrato = SV.ID_Contrato
    AND C.Fecha >= H.Fecha_Desde
    AND (
        H.Fecha_Hasta IS NULL
        OR C.Fecha <= H.Fecha_Hasta
    )

INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

WHERE EXISTS
(
    SELECT 1
    FROM #Cruces_Vacaciones_Licencias AS CV
    WHERE CV.ID_Solicitud_Vacaciones =
          SV.ID_Solicitud_Vacaciones
);


-- Inspección del contrato con múltiples interrupciones

SELECT
    ID_Solicitud_Vacaciones,
    ID_Contrato,
    Fecha,
    Es_Dia_Habil_Vacaciones,
    Cubierto_Por_Licencia,

    CASE
        WHEN Cubierto_Por_Licencia = 1
            THEN N'Licencia médica'

        ELSE N'Vacaciones'
    END AS Estado_Dia

FROM #Vacaciones_Diarias

WHERE ID_Solicitud_Vacaciones = 532

ORDER BY Fecha;


-- Reconstrucción de vacaciones efectivamente disfrutadas

DROP TABLE IF EXISTS #Vacaciones_Regularizadas;

;WITH Dias_Efectivos AS
(
    SELECT
        ID_Solicitud_Vacaciones,
        ID_Contrato,
        Fecha,
        Es_Dia_Habil_Vacaciones,

        ROW_NUMBER() OVER
        (
            PARTITION BY ID_Solicitud_Vacaciones
            ORDER BY Fecha
        ) AS Numero_Fila

    FROM #Vacaciones_Diarias

    WHERE Cubierto_Por_Licencia = 0
),

Segmentos AS
(
    SELECT
        *,

        DATEADD(
            DAY,
            -CAST(Numero_Fila AS INT),
            Fecha
        ) AS Grupo_Consecutivo

    FROM Dias_Efectivos
)

SELECT
    ID_Solicitud_Vacaciones,
    ID_Contrato,

    MIN(Fecha) AS Fecha_Inicio,

    MAX(Fecha) AS Fecha_Fin,

    COUNT(*) AS Dias_Corridos,

    SUM(Es_Dia_Habil_Vacaciones)
        AS Dias_Habiles

INTO #Vacaciones_Regularizadas

FROM Segmentos

GROUP BY
    ID_Solicitud_Vacaciones,
    ID_Contrato,
    Grupo_Consecutivo;

-- Inspección de segmentos efectivos

SELECT *
FROM #Vacaciones_Regularizadas
ORDER BY
    ID_Contrato,
    ID_Solicitud_Vacaciones,
    Fecha_Inicio;


-- Conciliación de días disfrutados y restituidos

DROP TABLE IF EXISTS #Conciliacion_Vacaciones;

SELECT
    SV.ID_Solicitud_Vacaciones,
    SV.ID_Contrato,

    SV.Dias_Habiles_Solicitados
        AS Dias_Habiles_Originales,

    COALESCE(SUM(VR.Dias_Habiles), 0)
        AS Dias_Habiles_Disfrutados,

    SV.Dias_Habiles_Solicitados
        - COALESCE(SUM(VR.Dias_Habiles), 0)
        AS Dias_Habiles_Restituidos,

    COUNT(VR.ID_Solicitud_Vacaciones)
        AS Segmentos_Generados

INTO #Conciliacion_Vacaciones

FROM dbo.Solicitudes_Vacaciones AS SV

LEFT JOIN #Vacaciones_Regularizadas AS VR
    ON SV.ID_Solicitud_Vacaciones =
       VR.ID_Solicitud_Vacaciones

WHERE EXISTS
(
    SELECT 1
    FROM #Cruces_Vacaciones_Licencias AS CV
    WHERE CV.ID_Solicitud_Vacaciones =
          SV.ID_Solicitud_Vacaciones
)

GROUP BY
    SV.ID_Solicitud_Vacaciones,
    SV.ID_Contrato,
    SV.Dias_Habiles_Solicitados;


-- Resultados de la regularización

SELECT *
FROM #Conciliacion_Vacaciones
ORDER BY ID_Contrato;

-- Resumen general

SELECT
    COUNT(*) AS Solicitudes_Regularizadas,

    SUM(Dias_Habiles_Originales)
        AS Dias_Originales,

    SUM(Dias_Habiles_Disfrutados)
        AS Dias_Disfrutados,

    SUM(Dias_Habiles_Restituidos)
        AS Dias_Restituidos,

    SUM(Segmentos_Generados)
        AS Total_Segmentos,

    SUM(
        CASE
            WHEN Segmentos_Generados = 0
            THEN 1 ELSE 0
        END
    ) AS Vacaciones_Totalmente_Cubiertas

FROM #Conciliacion_Vacaciones;

-- Validar inconsistencias

SELECT *
FROM #Conciliacion_Vacaciones
WHERE Dias_Habiles_Restituidos < 0
   OR Dias_Habiles_Disfrutados < 0
   OR Dias_Habiles_Originales <>
      Dias_Habiles_Disfrutados
      + Dias_Habiles_Restituidos;

-- Auditoría previa a la regularización definitiva
-- Validación de cobertura de las solicitudes afectadas

SELECT
    SV.ID_Solicitud_Vacaciones,
    SV.ID_Contrato,
    SV.Dias_Corridos,
    SV.Dias_Habiles_Solicitados,

    COUNT(VD.Fecha) AS Dias_Registrados,

    COUNT(DISTINCT VD.Fecha) AS Dias_Distintos,

    SUM(VD.Es_Dia_Habil_Vacaciones)
        AS Dias_Habiles_Recalculados

FROM dbo.Solicitudes_Vacaciones AS SV

LEFT JOIN #Vacaciones_Diarias AS VD
    ON SV.ID_Solicitud_Vacaciones =
       VD.ID_Solicitud_Vacaciones

WHERE EXISTS
(
    SELECT 1
    FROM #Cruces_Vacaciones_Licencias AS CV
    WHERE CV.ID_Solicitud_Vacaciones =
          SV.ID_Solicitud_Vacaciones
)

GROUP BY
    SV.ID_Solicitud_Vacaciones,
    SV.ID_Contrato,
    SV.Dias_Corridos,
    SV.Dias_Habiles_Solicitados

HAVING COUNT(VD.Fecha) <> SV.Dias_Corridos

    OR COUNT(DISTINCT VD.Fecha) <> SV.Dias_Corridos

    OR SUM(VD.Es_Dia_Habil_Vacaciones) <>
       SV.Dias_Habiles_Solicitados;

-- Conciliación independiente de días restituidos

SELECT
    CV.ID_Solicitud_Vacaciones,
    CV.ID_Contrato,
    CV.Dias_Habiles_Restituidos,

    SUM(
        CASE
            WHEN VD.Cubierto_Por_Licencia = 1
             AND VD.Es_Dia_Habil_Vacaciones = 1
            THEN 1
            ELSE 0
        END
    ) AS Dias_Restituidos_Recalculados

FROM #Conciliacion_Vacaciones AS CV

LEFT JOIN #Vacaciones_Diarias AS VD
    ON CV.ID_Solicitud_Vacaciones =
       VD.ID_Solicitud_Vacaciones

GROUP BY
    CV.ID_Solicitud_Vacaciones,
    CV.ID_Contrato,
    CV.Dias_Habiles_Restituidos

HAVING CV.Dias_Habiles_Restituidos <>
    SUM(
        CASE
            WHEN VD.Cubierto_Por_Licencia = 1
             AND VD.Es_Dia_Habil_Vacaciones = 1
            THEN 1
            ELSE 0
        END
    );

-- Validación de vacaciones regularizadas
-- frente a licencias médicas

SELECT
    V.ID_Solicitud_Vacaciones,
    V.ID_Contrato,

    V.Fecha_Inicio AS Inicio_Vacaciones,
    V.Fecha_Fin AS Fin_Vacaciones,

    L.Fecha_Inicio AS Inicio_Licencia,
    L.Fecha_Fin AS Fin_Licencia

FROM #Vacaciones_Regularizadas AS V

INNER JOIN #Licencias_Simuladas AS L
    ON V.ID_Contrato = L.ID_Contrato

    AND V.Fecha_Inicio <= L.Fecha_Fin
    AND L.Fecha_Inicio <= V.Fecha_Fin;

-- Identificación de segmentos únicamente inhábiles

SELECT *
FROM #Vacaciones_Regularizadas
WHERE Dias_Habiles = 0
ORDER BY ID_Contrato, Fecha_Inicio;

-- Proyección de la carga definitiva
-- Proyección de registros después de regularizar

SELECT
    (SELECT COUNT(*)
     FROM dbo.Absentismos
     WHERE ID_Tipo_Absentismo = 1)
        AS Vacaciones_Actuales,

    (SELECT COUNT(DISTINCT ID_Absentismo)
     FROM #Cruces_Vacaciones_Licencias)
        AS Registros_A_Reemplazar,

    (SELECT COUNT(*)
     FROM #Vacaciones_Regularizadas)
        AS Nuevos_Segmentos,

    (SELECT COUNT(*)
     FROM dbo.Absentismos
     WHERE ID_Tipo_Absentismo = 1)
    -
    (SELECT COUNT(DISTINCT ID_Absentismo)
     FROM #Cruces_Vacaciones_Licencias)
    +
    (SELECT COUNT(*)
     FROM #Vacaciones_Regularizadas)
        AS Vacaciones_Finales_Proyectadas,

    (SELECT COUNT(*)
     FROM #Licencias_Simuladas)
        AS Licencias_A_Insertar;

-- Resguardar los registros originales
-- Resguardo temporal de vacaciones originales

DROP TABLE IF EXISTS #Respaldo_Vacaciones_Afectadas;

SELECT A.*
INTO #Respaldo_Vacaciones_Afectadas
FROM dbo.Absentismos AS A

WHERE A.ID_Tipo_Absentismo = 1

AND EXISTS
(
    SELECT 1
    FROM #Cruces_Vacaciones_Licencias AS CV
    WHERE CV.ID_Absentismo = A.ID_Absentismo
);

SELECT COUNT(*) AS Registros_Respaldados
FROM #Respaldo_Vacaciones_Afectadas;

-- Ejecutar la transacción
-- Regularización definitiva y carga de licencias

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @Eliminados INT;
    DECLARE @Vacaciones_Insertadas INT;
    DECLARE @Licencias_Insertadas INT;

    -- 1. Eliminar vacaciones originales afectadas

    DELETE A
    FROM dbo.Absentismos AS A

    WHERE A.ID_Tipo_Absentismo = 1

    AND EXISTS
    (
        SELECT 1
        FROM #Respaldo_Vacaciones_Afectadas AS R
        WHERE R.ID_Absentismo = A.ID_Absentismo
    );

    SET @Eliminados = @@ROWCOUNT;

    IF @Eliminados <> 50
        THROW 50001,
        N'Cantidad incorrecta de registros eliminados.', 1;


    -- 2. Insertar segmentos regularizados

    INSERT INTO dbo.Absentismos
    (
        ID_Contrato,
        ID_Tipo_Absentismo,
        Fecha_Inicio,
        Fecha_Fin,
        Dias_Habiles,
        Horas_Absentismo,
        Es_Planificado,
        Origen_Registro,
        ID_Solicitud_Vacaciones
    )
    SELECT
        V.ID_Contrato,
        1,
        V.Fecha_Inicio,
        V.Fecha_Fin,
        V.Dias_Habiles,
        NULL,
        SV.Es_Planificado,
        SV.Origen_Registro,
        V.ID_Solicitud_Vacaciones

    FROM #Vacaciones_Regularizadas AS V

    INNER JOIN dbo.Solicitudes_Vacaciones AS SV
        ON V.ID_Solicitud_Vacaciones =
           SV.ID_Solicitud_Vacaciones;

    SET @Vacaciones_Insertadas = @@ROWCOUNT;

    IF @Vacaciones_Insertadas <> 64
        THROW 50002,
        N'Cantidad incorrecta de segmentos insertados.', 1;


    -- 3. Insertar licencias médicas

    INSERT INTO dbo.Absentismos
    (
        ID_Contrato,
        ID_Tipo_Absentismo,
        Fecha_Inicio,
        Fecha_Fin,
        Dias_Habiles,
        Horas_Absentismo,
        Es_Planificado,
        Origen_Registro,
        ID_Solicitud_Vacaciones
    )
    SELECT
        L.ID_Contrato,
        TA.ID_Tipo_Absentismo,
        L.Fecha_Inicio,
        L.Fecha_Fin,
        NULL,
        NULL,
        0,
        N'Licencia',
        NULL

    FROM #Licencias_Simuladas AS L

    INNER JOIN dbo.Tipos_Absentismo AS TA
        ON L.Codigo_Absentismo =
           TA.Codigo_Absentismo

    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Absentismos AS A
        WHERE A.ID_Contrato = L.ID_Contrato
          AND A.ID_Tipo_Absentismo =
              TA.ID_Tipo_Absentismo
          AND A.Fecha_Inicio = L.Fecha_Inicio
          AND A.Fecha_Fin = L.Fecha_Fin
    );

    SET @Licencias_Insertadas = @@ROWCOUNT;

    IF @Licencias_Insertadas <> 1225
        THROW 50003,
        N'Cantidad incorrecta de licencias insertadas.', 1;


    -- 4. Validar cantidad final de absentismos

    IF (SELECT COUNT(*) FROM dbo.Absentismos) <> 2472
        THROW 50004,
        N'El total de absentismos no coincide.', 1;


    -- 5. Validar días efectivos de vacaciones

    IF (
        SELECT COALESCE(SUM(Dias_Habiles), 0)
        FROM dbo.Absentismos
        WHERE ID_Tipo_Absentismo = 1
    ) <> 15105

        THROW 50005,
        N'Diferencia en los días hábiles de vacaciones.', 1;


    -- 6. Validar ausencia de superposiciones

    IF EXISTS
    (
        SELECT 1
        FROM dbo.Absentismos AS A1

        INNER JOIN dbo.Absentismos AS A2
            ON A1.ID_Contrato = A2.ID_Contrato
            AND A1.ID_Absentismo < A2.ID_Absentismo
            AND A1.Fecha_Inicio <= A2.Fecha_Fin
            AND A2.Fecha_Inicio <= A1.Fecha_Fin
    )
        THROW 50006,
        N'Se detectaron absentismos superpuestos.', 1;


    COMMIT TRANSACTION;

    SELECT
        N'Transacción exitosa' AS Resultado,
        @Eliminados AS Registros_Eliminados,
        @Vacaciones_Insertadas AS Segmentos_Insertados,
        @Licencias_Insertadas AS Licencias_Insertadas;

END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Resumen de nuestra tabla de absentismos
-- Resumen de absentismos definitivos

SELECT
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo,

    COUNT(*) AS Total_Registros,

    COUNT(DISTINCT A.ID_Contrato)
        AS Total_Contratos,

    SUM(A.Dias_Corridos)
        AS Total_Dias_Corridos,

    SUM(A.Dias_Habiles)
        AS Total_Dias_Habiles

FROM dbo.Absentismos AS A

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo =
       TA.ID_Tipo_Absentismo

GROUP BY
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo

ORDER BY TA.Codigo_Absentismo;

-- Conciliación de días restituidos
-- Conciliación definitiva de vacaciones

SELECT
    (
        SELECT SUM(Dias_Habiles_Solicitados)
        FROM dbo.Solicitudes_Vacaciones
    ) AS Dias_Solicitados,

    (
        SELECT SUM(Dias_Habiles)
        FROM dbo.Absentismos
        WHERE ID_Tipo_Absentismo = 1
    ) AS Dias_Disfrutados,

    (
        SELECT SUM(Dias_Habiles_Solicitados)
        FROM dbo.Solicitudes_Vacaciones
    )
    -
    (
        SELECT SUM(Dias_Habiles)
        FROM dbo.Absentismos
        WHERE ID_Tipo_Absentismo = 1
    ) AS Dias_Restituidos;

-- Preparación del módulo de maternidad
-- Inspección de estructura de colaboradores

SELECT
    ORDINAL_POSITION,
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE

FROM INFORMATION_SCHEMA.COLUMNS

WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'Colaboradores'

ORDER BY ORDINAL_POSITION;

-- Verificación del catálogo de absentismos
-- Revisión de tipos de absentismo maternal

SELECT *
FROM dbo.Tipos_Absentismo
WHERE Codigo_Absentismo IN
(
    'PRE',
    'PREP',
    'POST',
    'PPP'
);

-- Verificación de estructura y restricciones

EXEC sp_help 'dbo.Tipos_Absentismo';

-- Incorporar los nuevos tipos de absentismo
-- Ampliación del catálogo de absentismos maternales

INSERT INTO dbo.Tipos_Absentismo
(
    Codigo_Absentismo,
    Nombre_Absentismo,
    Categoria_Absentismo,
    Base_Calculo,
    Descripcion,
    Estado
)

SELECT
    V.Codigo,
    V.Nombre,
    N'Maternidad',
    N'Días corridos',
    V.Descripcion,
    1

FROM
(
    VALUES
    (
        'PREP',
        N'Prórroga prenatal',
        N'Extensión del descanso prenatal por retraso del nacimiento'
    ),
    (
        'PPP',
        N'Permiso postnatal parental',
        N'Permiso generado automáticamente al registrar el postnatal'
    )

) AS V (Codigo, Nombre, Descripcion)

WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Tipos_Absentismo AS TA
    WHERE TA.Codigo_Absentismo = V.Codigo
);

SELECT @@ROWCOUNT AS Tipos_Insertados;

-- Verificación del catálogo maternal

SELECT *
FROM dbo.Tipos_Absentismo
WHERE Categoria_Absentismo = N'Maternidad'
ORDER BY ID_Tipo_Absentismo;

-- Verificar la distribución de colaboradores por sexo
-- Distribución de colaboradores por sexo

SELECT
    Sexo,
    COUNT(*) AS Total_Colaboradores,

    MIN(Fecha_Nacimiento)
        AS Fecha_Nacimiento_Minima,

    MAX(Fecha_Nacimiento)
        AS Fecha_Nacimiento_Maxima,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS Porcentaje

FROM dbo.Colaboradores

GROUP BY Sexo;

-- Verificación del estado actual de absentismos
-- Control de absentismos antes de generar maternidad

SELECT
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo,

    COUNT(A.ID_Absentismo) AS Total_Registros

FROM dbo.Tipos_Absentismo AS TA

LEFT JOIN dbo.Absentismos AS A
    ON TA.ID_Tipo_Absentismo =
       A.ID_Tipo_Absentismo

GROUP BY
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo

ORDER BY TA.Codigo_Absentismo;

-- Selección de población candidata a maternidad
-- Generación de exposición histórica a maternidad

DROP TABLE IF EXISTS #Exposicion_Maternidad;

;WITH Poblacion AS
(
    SELECT
        E.ID_Contrato,
        E.ID_Colaborador,
        E.Anio,
        E.Fecha_Desde,
        E.Fecha_Hasta,
        C.Fecha_Nacimiento,

        DATEADD(YEAR, 20, C.Fecha_Nacimiento)
            AS Fecha_Edad_Minima,

        DATEADD(
            DAY, -1,
            DATEADD(YEAR, 46, C.Fecha_Nacimiento)
        ) AS Fecha_Edad_Maxima

    FROM #Exposicion_Licencias AS E

    INNER JOIN dbo.Colaboradores AS C
        ON E.ID_Colaborador = C.ID_Colaborador

    WHERE C.Sexo = N'Femenino'
),

Periodos AS
(
    SELECT
        *,

        CASE
            WHEN Fecha_Desde > Fecha_Edad_Minima
                THEN Fecha_Desde
            ELSE Fecha_Edad_Minima
        END AS Fecha_Desde_Elegible,

        CASE
            WHEN Fecha_Hasta < Fecha_Edad_Maxima
                THEN Fecha_Hasta
            ELSE Fecha_Edad_Maxima
        END AS Fecha_Hasta_Elegible

    FROM Poblacion
)

SELECT
    *,

    DATEDIFF(
        DAY,
        Fecha_Desde_Elegible,
        Fecha_Hasta_Elegible
    ) + 1 AS Dias_Exposicion_Elegible

INTO #Exposicion_Maternidad

FROM Periodos

WHERE Fecha_Desde_Elegible <= Fecha_Hasta_Elegible;

-- Inspección de población candidata

SELECT TOP (50) *
FROM #Exposicion_Maternidad
ORDER BY ID_Colaborador, Anio;


-- Distribución anual de exposición maternal

SELECT
    Anio,

    COUNT(DISTINCT ID_Colaborador)
        AS Colaboradoras_Candidatas,

    COUNT(DISTINCT ID_Contrato)
        AS Contratos_Elegibles,

    SUM(Dias_Exposicion_Elegible)
        AS Total_Dias_Exposicion,

    CAST(
        SUM(
            0.03 * Dias_Exposicion_Elegible /
            DATEDIFF(
                DAY,
                DATEFROMPARTS(Anio, 1, 1),
                DATEFROMPARTS(Anio + 1, 1, 1)
            )
        )
        AS DECIMAL(10,2)
    ) AS Eventos_Maternales_Esperados

FROM #Exposicion_Maternidad

GROUP BY Anio

ORDER BY Anio;

-- Auditoría de períodos elegibles
-- Validación de exposición maternal

SELECT *
FROM #Exposicion_Maternidad

WHERE Fecha_Desde_Elegible > Fecha_Hasta_Elegible

   OR Fecha_Desde_Elegible < Fecha_Desde

   OR Fecha_Hasta_Elegible > Fecha_Hasta

   OR Fecha_Desde_Elegible < Fecha_Edad_Minima

   OR Fecha_Hasta_Elegible > Fecha_Edad_Maxima

   OR Dias_Exposicion_Elegible NOT BETWEEN 1 AND 366

   OR Fecha_Hasta_Elegible > '20261216';

-- Resumen general
-- Resumen general de población maternal

SELECT
    COUNT(*) AS Total_Periodos_Elegibles,

    COUNT(DISTINCT ID_Colaborador)
        AS Total_Colaboradoras_Candidatas,

    COUNT(DISTINCT ID_Contrato)
        AS Total_Contratos_Elegibles,

    SUM(Dias_Exposicion_Elegible)
        AS Total_Dias_Exposicion,

    CAST(
        SUM(
            0.03 * Dias_Exposicion_Elegible /
            DATEDIFF(
                DAY,
                DATEFROMPARTS(Anio, 1, 1),
                DATEFROMPARTS(Anio + 1, 1, 1)
            )
        )
        AS DECIMAL(10,2)
    ) AS Total_Eventos_Esperados

FROM #Exposicion_Maternidad;

-- Simulación de eventos maternales
-- Generación de semillas para eventos maternales

DROP TABLE IF EXISTS #Semillas_Maternidad;

SELECT
    E.*,

    CAST(
        0.03 * E.Dias_Exposicion_Elegible /
        DATEDIFF(
            DAY,
            DATEFROMPARTS(E.Anio, 1, 1),
            DATEFROMPARTS(E.Anio + 1, 1, 1)
        )
        AS DECIMAL(12,8)
    ) AS Probabilidad_Ajustada,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 1000000 AS Semilla_Evento,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Semilla_Fecha,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 100 AS Probabilidad_Prenatal,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Semilla_Duracion_Pre,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 100 AS Probabilidad_Postnatal

INTO #Semillas_Maternidad

FROM #Exposicion_Maternidad AS E;


-- Selección de eventos maternales potenciales

DROP TABLE IF EXISTS #Maternidad_Candidata;

SELECT
    *,

    CAST(
        DATEADD(
            DAY,
            CAST(
                Semilla_Fecha
                % Dias_Exposicion_Elegible
                AS INT
            ),
            Fecha_Desde_Elegible
        )
        AS DATE
    ) AS Fecha_Parto

INTO #Maternidad_Candidata

FROM #Semillas_Maternidad

WHERE Semilla_Evento / 1000000.0
      < Probabilidad_Ajustada;

      
-- Asignación de escenarios maternales

DROP TABLE IF EXISTS #Escenarios_Maternidad;

SELECT
    *,

    CASE
        WHEN Probabilidad_Prenatal < 75
            THEN N'Ordinario'

        WHEN Probabilidad_Prenatal < 90
            THEN N'Adelanto leve'

        WHEN Probabilidad_Prenatal < 95
            THEN N'Adelanto considerable'

        ELSE N'Prorrogado'

    END AS Escenario_Prenatal,

    42 AS Dias_Prenatal_Otorgados,

    CASE
        WHEN Probabilidad_Prenatal < 75
            THEN 42

        WHEN Probabilidad_Prenatal < 90
            THEN 30 + Semilla_Duracion_Pre % 12

        WHEN Probabilidad_Prenatal < 95
            THEN 15 + Semilla_Duracion_Pre % 15

        ELSE 42

    END AS Dias_Prenatal_Efectivos,

    CASE
        WHEN Probabilidad_Prenatal >= 95
            THEN 2 + Semilla_Duracion_Pre % 5

        ELSE 0

    END AS Dias_Prorroga_Prenatal,

    CASE
        WHEN Probabilidad_Postnatal < 97
            THEN N'Ordinario'

        WHEN Probabilidad_Postnatal < 99
            THEN N'Extensión especial'

        ELSE N'Parto gemelar'

    END AS Escenario_Postnatal,

    CASE
        WHEN Probabilidad_Postnatal < 97
            THEN 84

        WHEN Probabilidad_Postnatal < 99
            THEN 126

        ELSE 91

    END AS Dias_Postnatal,

    84 AS Dias_Postnatal_Parental

INTO #Escenarios_Maternidad

FROM #Maternidad_Candidata;


-- Construcción cronológica de eventos maternales

DROP TABLE IF EXISTS #Eventos_Maternales;

SELECT
    ID_Contrato,
    ID_Colaborador,
    Anio,
    Fecha_Nacimiento,
    Fecha_Parto,

    DATEDIFF(YEAR, Fecha_Nacimiento, Fecha_Parto)
    -
    CASE
        WHEN DATEADD(
            YEAR,
            DATEDIFF(
                YEAR,
                Fecha_Nacimiento,
                Fecha_Parto
            ),
            Fecha_Nacimiento
        ) > Fecha_Parto
        THEN 1 ELSE 0
    END AS Edad_Al_Parto,

    Escenario_Prenatal,
    Escenario_Postnatal,

    Dias_Prenatal_Otorgados,
    Dias_Prenatal_Efectivos,
    Dias_Prorroga_Prenatal,
    Dias_Postnatal,
    Dias_Postnatal_Parental,

    DATEADD(
        DAY,
        -CAST(
            Dias_Prenatal_Efectivos
            + Dias_Prorroga_Prenatal AS INT
        ),
        Fecha_Parto
    ) AS Inicio_Prenatal,

    DATEADD(
        DAY,
        -CAST(Dias_Prorroga_Prenatal AS INT) - 1,
        Fecha_Parto
    ) AS Fin_Prenatal,

    DATEADD(
        DAY,
        CAST(
            Dias_Prenatal_Otorgados
            - Dias_Prenatal_Efectivos
            - Dias_Prorroga_Prenatal AS INT
        ),
        Fecha_Parto
    ) AS Fecha_Probable_Parto,

    CASE
        WHEN Dias_Prorroga_Prenatal > 0
        THEN DATEADD(
            DAY,
            -CAST(Dias_Prorroga_Prenatal AS INT),
            Fecha_Parto
        )
    END AS Inicio_Prorroga,

    CASE
        WHEN Dias_Prorroga_Prenatal > 0
        THEN DATEADD(DAY, -1, Fecha_Parto)
    END AS Fin_Prorroga,

    Fecha_Parto AS Inicio_Postnatal,

    DATEADD(
        DAY,
        Dias_Postnatal - 1,
        Fecha_Parto
    ) AS Fin_Postnatal,

    DATEADD(
        DAY,
        Dias_Postnatal,
        Fecha_Parto
    ) AS Inicio_Parental,

    DATEADD(
        DAY,
        Dias_Postnatal
        + Dias_Postnatal_Parental - 1,
        Fecha_Parto
    ) AS Fin_Parental

INTO #Eventos_Maternales

FROM #Escenarios_Maternidad;

-- Inspección de eventos maternales

SELECT *
FROM #Eventos_Maternales
ORDER BY ID_Colaborador, Fecha_Parto;

-- Resumen de la simulación
-- Resumen general de eventos maternales

SELECT
    COUNT(*) AS Total_Eventos,

    COUNT(DISTINCT ID_Colaborador)
        AS Total_Colaboradoras,

    SUM(Dias_Prenatal_Efectivos)
        AS Total_Dias_Prenatal,

    SUM(Dias_Prorroga_Prenatal)
        AS Total_Dias_Prorroga,

    SUM(Dias_Postnatal)
        AS Total_Dias_Postnatal,

    SUM(Dias_Postnatal_Parental)
        AS Total_Dias_Parental

FROM #Eventos_Maternales;


-- Distribución de escenarios prenatales

SELECT
    Escenario_Prenatal,
    COUNT(*) AS Total_Eventos,
    MIN(Dias_Prenatal_Efectivos) AS Minimo_Dias,
    MAX(Dias_Prenatal_Efectivos) AS Maximo_Dias,
    SUM(Dias_Prorroga_Prenatal) AS Dias_Prorroga

FROM #Eventos_Maternales

GROUP BY Escenario_Prenatal;


-- Distribución de escenarios postnatales

SELECT
    Escenario_Postnatal,
    Dias_Postnatal,
    COUNT(*) AS Total_Eventos

FROM #Eventos_Maternales

GROUP BY
    Escenario_Postnatal,
    Dias_Postnatal;

-- Validación y generación de prenatal
-- Validación de vigencia contractual
-- Auditoría de vigencia contractual de maternidad

SELECT
    E.ID_Contrato,
    E.ID_Colaborador,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo,
    E.Inicio_Prenatal,
    E.Fecha_Parto,
    E.Fin_Postnatal,
    E.Fin_Parental,

    CASE
        WHEN E.Inicio_Prenatal < C.Fecha_Ingreso
            THEN N'Prenatal anterior al ingreso'

        WHEN E.Fecha_Parto > C.Fecha_Termino_Efectivo
            THEN N'Parto posterior al término contractual'

        WHEN E.Fin_Parental > C.Fecha_Termino_Efectivo
            THEN N'Descanso posterior al término contractual'

    END AS Observacion

FROM #Eventos_Maternales AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato

WHERE E.Inicio_Prenatal < C.Fecha_Ingreso

   OR (
        C.Fecha_Termino_Efectivo IS NOT NULL
        AND E.Fin_Parental > C.Fecha_Termino_Efectivo
   );

-- Validación de continuidad cronológica
-- Auditoría de continuidad de descansos maternales

SELECT *
FROM #Eventos_Maternales

WHERE Edad_Al_Parto NOT BETWEEN 20 AND 45

   OR DATEDIFF(
        DAY, Inicio_Prenatal, Fin_Prenatal
   ) + 1 <> Dias_Prenatal_Efectivos

   OR (
        Dias_Prorroga_Prenatal = 0
        AND DATEADD(DAY, 1, Fin_Prenatal)
            <> Inicio_Postnatal
   )

   OR (
        Dias_Prorroga_Prenatal > 0
        AND (
            Inicio_Prorroga IS NULL
            OR Fin_Prorroga IS NULL
            OR DATEADD(DAY, 1, Fin_Prenatal)
                <> Inicio_Prorroga
            OR DATEADD(DAY, 1, Fin_Prorroga)
                <> Inicio_Postnatal
            OR DATEDIFF(
                DAY, Inicio_Prorroga, Fin_Prorroga
            ) + 1 <> Dias_Prorroga_Prenatal
        )
   )

   OR Inicio_Postnatal <> Fecha_Parto

   OR DATEDIFF(
        DAY, Inicio_Postnatal, Fin_Postnatal
   ) + 1 <> Dias_Postnatal

   OR DATEADD(DAY, 1, Fin_Postnatal)
        <> Inicio_Parental

   OR DATEDIFF(
        DAY, Inicio_Parental, Fin_Parental
   ) + 1 <> 84;

-- Validación del intervalo entre nacimientos
-- Validación de intervalo entre nacimientos

;WITH Nacimientos AS
(
    SELECT
        ID_Colaborador,
        ID_Contrato,
        Fecha_Parto,

        LAG(Fecha_Parto) OVER
        (
            PARTITION BY ID_Colaborador
            ORDER BY Fecha_Parto
        ) AS Fecha_Parto_Anterior

    FROM #Eventos_Maternales
)

SELECT *
FROM Nacimientos

WHERE Fecha_Parto_Anterior IS NOT NULL

  AND Fecha_Parto <
      DATEADD(MONTH, 24, Fecha_Parto_Anterior);

-- Generación temporal de prenatal y prórrogas
-- Generación temporal de licencias prenatales

DROP TABLE IF EXISTS #Prenatales_Simulados;

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Parto,
    'PRE' AS Codigo_Absentismo,
    Inicio_Prenatal AS Fecha_Inicio,
    Fin_Prenatal AS Fecha_Fin,
    Dias_Prenatal_Efectivos AS Dias_Corridos,

    CAST(1 AS BIT) AS Es_Planificado,

    N'Licencia' AS Origen_Registro

INTO #Prenatales_Simulados

FROM #Eventos_Maternales

UNION ALL

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Parto,
    'PREP',
    Inicio_Prorroga,
    Fin_Prorroga,
    Dias_Prorroga_Prenatal,
    CAST(0 AS BIT),
    N'Licencia'

FROM #Eventos_Maternales

WHERE Dias_Prorroga_Prenatal > 0;

-- Inspección y resumen de prenatales
-- Inspección de licencias prenatales

SELECT *
FROM #Prenatales_Simulados
ORDER BY ID_Colaborador, Fecha_Inicio;


-- Resumen de licencias prenatales

SELECT
    Codigo_Absentismo,
    COUNT(*) AS Total_Registros,
    SUM(Dias_Corridos) AS Total_Dias,
    MIN(Dias_Corridos) AS Minimo_Dias,
    MAX(Dias_Corridos) AS Maximo_Dias

FROM #Prenatales_Simulados

GROUP BY Codigo_Absentismo;

-- Identificación anticipada de cruces con otros absentismos
-- Identificación de absentismos coincidentes

SELECT
    E.ID_Colaborador,
    E.ID_Contrato AS Contrato_Maternidad,
    A.ID_Contrato AS Contrato_Absentismo,
    E.Fecha_Parto,
    E.Inicio_Prenatal,
    E.Fin_Parental,

    A.ID_Absentismo,
    TA.Codigo_Absentismo,

    A.Fecha_Inicio AS Inicio_Absentismo,
    A.Fecha_Fin AS Fin_Absentismo,

    A.ID_Solicitud_Vacaciones

FROM #Eventos_Maternales AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Colaborador = C.ID_Colaborador

INNER JOIN dbo.Absentismos AS A
    ON C.ID_Contrato = A.ID_Contrato

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo =
       TA.ID_Tipo_Absentismo

WHERE A.Fecha_Inicio <= E.Fin_Parental

  AND A.Fecha_Fin >= E.Inicio_Prenatal

ORDER BY
    E.ID_Colaborador,
    A.Fecha_Inicio;


-- Auditoría contractual de eventos maternales
-- Escenarios habituales y excepcionales

DROP TABLE IF EXISTS #Auditoria_Maternidad;

SELECT
    E.*,
    C.ID_Tipo_Contrato,
    C.Fecha_Ingreso,
    C.Fecha_Vencimiento_Pactado,
    C.Fecha_Termino_Efectivo,
    C.ID_Motivo_Desvinculacion,

    DATEADD(MONTH, 4, C.Fecha_Ingreso)
        AS Fecha_Minima_Excepcional,

    DATEADD(MONTH, 10, C.Fecha_Ingreso)
        AS Fecha_Minima_Habitual,

    DATEADD(
        DAY,
        E.Dias_Prenatal_Otorgados
        - E.Dias_Prenatal_Efectivos
        - E.Dias_Prorroga_Prenatal
        - 280,
        E.Fecha_Parto
    ) AS Inicio_Embarazo_Estimado,

    DATEADD(YEAR, 1, E.Fin_Postnatal)
        AS Fin_Fuero_Maternal,

    CASE
        WHEN E.Inicio_Prenatal <
             DATEADD(MONTH, 4, C.Fecha_Ingreso)
            THEN N'Requiere ajuste'

        WHEN E.Inicio_Prenatal <
             DATEADD(MONTH, 10, C.Fecha_Ingreso)
            THEN N'Excepcional'

        ELSE N'Habitual'

    END AS Escenario_Antiguedad

INTO #Auditoria_Maternidad

FROM #Eventos_Maternales AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato;

-- Identificación de ajustes contractuales
-- Evaluación de continuidad contractual

SELECT
    ID_Contrato,
    ID_Colaborador,
    ID_Tipo_Contrato,
    Fecha_Ingreso,
    Inicio_Prenatal,
    Fecha_Parto,
    Fecha_Minima_Excepcional,
    Fecha_Minima_Habitual,
    Escenario_Antiguedad,
    Inicio_Embarazo_Estimado,
    Fin_Fuero_Maternal,
    Fecha_Vencimiento_Pactado,
    Fecha_Termino_Efectivo,
    ID_Motivo_Desvinculacion,

    CASE
        WHEN Fecha_Termino_Efectivo BETWEEN
             Inicio_Embarazo_Estimado
             AND Fin_Fuero_Maternal
            THEN 1
        ELSE 0
    END AS Revisar_Desvinculacion,

    CASE
        WHEN Fecha_Vencimiento_Pactado BETWEEN
             Inicio_Embarazo_Estimado
             AND Fin_Fuero_Maternal
            THEN 1
        ELSE 0
    END AS Revisar_Continuidad

FROM #Auditoria_Maternidad

ORDER BY ID_Contrato;

-- Distribución de escenarios
-- Distribución de antigüedad maternal

SELECT
    Escenario_Antiguedad,
    COUNT(*) AS Total_Eventos,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS Porcentaje

FROM #Auditoria_Maternidad

GROUP BY Escenario_Antiguedad;

-- Inspección de catálogos
-- Catálogos para regularización contractual

SELECT *
FROM dbo.Tipos_Contrato;

SELECT *
FROM dbo.Motivos_Desvinculacion;

-- Proyección de ajustes de eventos maternales
-- Sin modificar las tablas permanentes

DROP TABLE IF EXISTS #Propuesta_Ajuste_Maternidad;

SELECT
    E.ID_Contrato,
    E.ID_Colaborador,
    A.Fecha_Ingreso,
    A.Escenario_Antiguedad,

    E.Inicio_Prenatal AS Inicio_Prenatal_Original,
    E.Fecha_Parto AS Fecha_Parto_Original,
    E.Fin_Parental AS Fin_Parental_Original,

    F.Nuevo_Inicio_Prenatal,

    DATEDIFF(
        DAY,
        E.Inicio_Prenatal,
        F.Nuevo_Inicio_Prenatal
    ) AS Dias_Desplazamiento,

    DATEADD(
        DAY,
        DATEDIFF(
            DAY,
            E.Inicio_Prenatal,
            F.Nuevo_Inicio_Prenatal
        ),
        E.Fecha_Parto
    ) AS Nueva_Fecha_Parto,

    DATEADD(
        DAY,
        DATEDIFF(
            DAY,
            E.Inicio_Prenatal,
            F.Nuevo_Inicio_Prenatal
        ),
        E.Fin_Parental
    ) AS Nuevo_Fin_Parental,

    A.Fecha_Vencimiento_Pactado,
    A.Fecha_Termino_Efectivo

INTO #Propuesta_Ajuste_Maternidad

FROM #Eventos_Maternales AS E

INNER JOIN #Auditoria_Maternidad AS A
    ON E.ID_Contrato = A.ID_Contrato
    AND E.Fecha_Parto = A.Fecha_Parto

CROSS APPLY
(
    SELECT
        CASE
            WHEN A.Escenario_Antiguedad = N'Requiere ajuste'
                THEN DATEADD(MONTH, 10, A.Fecha_Ingreso)
            ELSE E.Inicio_Prenatal
        END AS Nuevo_Inicio_Prenatal
) AS F;

-- Verificar propuesta de regularización

SELECT *
FROM #Propuesta_Ajuste_Maternidad

WHERE Dias_Desplazamiento > 0

ORDER BY ID_Contrato;

-- Validación de viabilidad temporal
-- Identificar eventos que requieren revisión adicional

SELECT
    ID_Contrato,
    ID_Colaborador,
    Fecha_Ingreso,
    Nuevo_Inicio_Prenatal,
    Nueva_Fecha_Parto,
    Nuevo_Fin_Parental,
    Fecha_Termino_Efectivo,

    CASE
        WHEN Nueva_Fecha_Parto > '20261216'
            THEN N'Parto posterior a fecha de corte'

        WHEN Fecha_Termino_Efectivo IS NOT NULL
            AND Nuevo_Fin_Parental > Fecha_Termino_Efectivo
            THEN N'Revisar continuidad contractual'

        ELSE N'Evento viable'
    END AS Resultado_Validacion

FROM #Propuesta_Ajuste_Maternidad

ORDER BY ID_Contrato;


-- Construcción de eventos maternales regularizados

DROP TABLE IF EXISTS #Eventos_Maternales_Regularizados;

SELECT
    E.ID_Contrato,
    E.ID_Colaborador,
    YEAR(P.Nueva_Fecha_Parto) AS Anio,
    E.Fecha_Nacimiento,

    P.Nueva_Fecha_Parto AS Fecha_Parto,

    DATEDIFF(
        YEAR,
        E.Fecha_Nacimiento,
        P.Nueva_Fecha_Parto
    )
    -
    CASE
        WHEN DATEADD(
            YEAR,
            DATEDIFF(
                YEAR,
                E.Fecha_Nacimiento,
                P.Nueva_Fecha_Parto
            ),
            E.Fecha_Nacimiento
        ) > P.Nueva_Fecha_Parto
        THEN 1
        ELSE 0
    END AS Edad_Al_Parto,

    E.Escenario_Prenatal,
    E.Escenario_Postnatal,
    E.Dias_Prenatal_Otorgados,
    E.Dias_Prenatal_Efectivos,
    E.Dias_Prorroga_Prenatal,
    E.Dias_Postnatal,
    E.Dias_Postnatal_Parental,

    P.Nuevo_Inicio_Prenatal AS Inicio_Prenatal,

    DATEADD(
        DAY, P.Dias_Desplazamiento, E.Fin_Prenatal
    ) AS Fin_Prenatal,

    DATEADD(
        DAY, P.Dias_Desplazamiento, E.Inicio_Prorroga
    ) AS Inicio_Prorroga,

    DATEADD(
        DAY, P.Dias_Desplazamiento, E.Fin_Prorroga
    ) AS Fin_Prorroga,

    DATEADD(
        DAY, P.Dias_Desplazamiento, E.Inicio_Postnatal
    ) AS Inicio_Postnatal,

    DATEADD(
        DAY, P.Dias_Desplazamiento, E.Fin_Postnatal
    ) AS Fin_Postnatal,

    DATEADD(
        DAY, P.Dias_Desplazamiento, E.Inicio_Parental
    ) AS Inicio_Parental,

    P.Nuevo_Fin_Parental AS Fin_Parental,

    P.Dias_Desplazamiento

INTO #Eventos_Maternales_Regularizados

FROM #Eventos_Maternales AS E

INNER JOIN #Propuesta_Ajuste_Maternidad AS P
    ON E.ID_Contrato = P.ID_Contrato
    AND E.Fecha_Parto = P.Fecha_Parto_Original

INNER JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato

WHERE P.Nueva_Fecha_Parto <= '20261216'

    AND P.Nuevo_Inicio_Prenatal >= C.Fecha_Ingreso

    AND (
        C.Fecha_Termino_Efectivo IS NULL
        OR P.Nuevo_Fin_Parental <= C.Fecha_Termino_Efectivo
    );

-- Inspección de eventos maternales regularizados

SELECT *
FROM #Eventos_Maternales_Regularizados
ORDER BY ID_Contrato, Fecha_Parto;

-- Resumen general de eventos maternales

SELECT
    COUNT(*) AS Total_Eventos,

    COUNT(DISTINCT ID_Colaborador)
        AS Total_Colaboradoras,

    SUM(
        CASE
            WHEN Dias_Desplazamiento > 0 THEN 1
            ELSE 0
        END
    ) AS Eventos_Ajustados,

    SUM(Dias_Prenatal_Efectivos)
        AS Total_Dias_Prenatal,

    SUM(Dias_Prorroga_Prenatal)
        AS Total_Dias_Prorroga,

    SUM(Dias_Postnatal)
        AS Total_Dias_Postnatal,

    SUM(Dias_Postnatal_Parental)
        AS Total_Dias_Parental

FROM #Eventos_Maternales_Regularizados;

-- Validación de eventos maternales regularizados
-- Validación de secuencia maternal regularizada

SELECT *
FROM #Eventos_Maternales_Regularizados

WHERE

    DATEDIFF(DAY, Inicio_Prenatal, Fin_Prenatal) + 1
        <> Dias_Prenatal_Efectivos

    OR Dias_Prenatal_Efectivos NOT BETWEEN 1 AND 42

    OR (
        Dias_Prorroga_Prenatal = 0
        AND DATEADD(DAY, 1, Fin_Prenatal)
            <> Inicio_Postnatal
    )

    OR (
        Dias_Prorroga_Prenatal > 0
        AND (
            Inicio_Prorroga IS NULL
            OR Fin_Prorroga IS NULL

            OR DATEADD(DAY, 1, Fin_Prenatal)
                <> Inicio_Prorroga

            OR DATEADD(DAY, 1, Fin_Prorroga)
                <> Inicio_Postnatal

            OR DATEDIFF(
                DAY, Inicio_Prorroga, Fin_Prorroga
            ) + 1 <> Dias_Prorroga_Prenatal
        )
    )

    OR Inicio_Postnatal <> Fecha_Parto

    OR DATEDIFF(DAY, Inicio_Postnatal, Fin_Postnatal) + 1
        <> Dias_Postnatal

    OR DATEADD(DAY, 1, Fin_Postnatal)
        <> Inicio_Parental

    OR DATEDIFF(DAY, Inicio_Parental, Fin_Parental) + 1
        <> Dias_Postnatal_Parental

    OR Dias_Postnatal_Parental <> 84;

-- Validación de antigüedad y vigencia contractual
-- Auditoría de vigencia contractual

SELECT
    E.ID_Contrato,
    E.ID_Colaborador,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo,
    E.Inicio_Prenatal,
    E.Fecha_Parto,
    E.Fin_Parental,
    E.Edad_Al_Parto

FROM #Eventos_Maternales_Regularizados AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato

WHERE E.Inicio_Prenatal < C.Fecha_Ingreso

    OR E.Fecha_Parto > '20261216'

    OR E.Edad_Al_Parto NOT BETWEEN 20 AND 45

    OR (
        C.Fecha_Termino_Efectivo IS NOT NULL
        AND E.Fin_Parental > C.Fecha_Termino_Efectivo
    );

-- Auditoría actualizada del fuero maternal
-- Auditoría actualizada de protección maternal

DROP TABLE IF EXISTS #Fuero_Maternal_Regularizado;

SELECT
    E.ID_Contrato,
    E.ID_Colaborador,
    C.ID_Tipo_Contrato,
    C.Fecha_Ingreso,
    E.Fecha_Parto,

    DATEADD(DAY, -280, E.Fecha_Parto)
        AS Inicio_Embarazo_Estimado,

    E.Fin_Postnatal,
    E.Fin_Parental,

    DATEADD(YEAR, 1, E.Fin_Postnatal)
        AS Fin_Fuero_Maternal,

    C.Fecha_Vencimiento_Pactado,
    C.Fecha_Termino_Efectivo,
    C.ID_Motivo_Desvinculacion

INTO #Fuero_Maternal_Regularizado

FROM #Eventos_Maternales_Regularizados AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato;

-- Identificación de conflictos durante el fuero

SELECT *
FROM #Fuero_Maternal_Regularizado

WHERE Fecha_Termino_Efectivo BETWEEN
        Inicio_Embarazo_Estimado
        AND Fin_Fuero_Maternal

    OR Fecha_Vencimiento_Pactado BETWEEN
        Inicio_Embarazo_Estimado
        AND Fin_Fuero_Maternal;

-- Identificación de nuevos cruces de absentismos
-- Identificación de cruces actualizados

DROP TABLE IF EXISTS #Cruces_Maternidad_Regularizados;

SELECT
    E.ID_Colaborador,
    E.ID_Contrato AS Contrato_Maternidad,
    A.ID_Contrato AS Contrato_Absentismo,
    E.Fecha_Parto,
    E.Inicio_Prenatal,
    E.Fin_Parental,

    A.ID_Absentismo,
    TA.Codigo_Absentismo,
    A.Fecha_Inicio AS Inicio_Absentismo,
    A.Fecha_Fin AS Fin_Absentismo,
    A.ID_Solicitud_Vacaciones,

    A.Dias_Corridos,
    A.Dias_Habiles

INTO #Cruces_Maternidad_Regularizados

FROM #Eventos_Maternales_Regularizados AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Colaborador = C.ID_Colaborador

INNER JOIN dbo.Absentismos AS A
    ON C.ID_Contrato = A.ID_Contrato

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo = TA.ID_Tipo_Absentismo

WHERE A.Fecha_Inicio <= E.Fin_Parental
    AND A.Fecha_Fin >= E.Inicio_Prenatal;

    
-- Inspección y resumen de coincidencias
-- Detalle de coincidencias

SELECT *
FROM #Cruces_Maternidad_Regularizados
ORDER BY ID_Colaborador, Inicio_Absentismo;


-- Resumen de coincidencias por tipo

SELECT
    Codigo_Absentismo,
    COUNT(*) AS Total_Cruces,

    COUNT(DISTINCT ID_Colaborador)
        AS Colaboradoras_Afectadas,

    COUNT(DISTINCT ID_Absentismo)
        AS Absentismos_Afectados

FROM #Cruces_Maternidad_Regularizados

GROUP BY Codigo_Absentismo;

-- Clasificación de acciones de regularización
-- Clasificación de acciones por coincidencias maternales

DROP TABLE IF EXISTS #Regularizacion_Cruces_Maternidad;

SELECT
    *,

    CASE
        WHEN Inicio_Absentismo >= Inicio_Prenatal
            THEN Inicio_Absentismo
        ELSE Inicio_Prenatal
    END AS Inicio_Coincidencia,

    CASE
        WHEN Fin_Absentismo <= Fin_Parental
            THEN Fin_Absentismo
        ELSE Fin_Parental
    END AS Fin_Coincidencia,

    CASE
        WHEN Codigo_Absentismo IN ('LMC', 'LML')
            THEN N'Descartar licencia simulada'

        WHEN Codigo_Absentismo = 'VAC'
         AND Inicio_Absentismo >= Inicio_Prenatal
         AND Fin_Absentismo <= Fin_Parental
            THEN N'Restitución total de vacaciones'

        WHEN Codigo_Absentismo = 'VAC'
         AND Inicio_Absentismo < Inicio_Prenatal
         AND Fin_Absentismo > Fin_Parental
            THEN N'Conservar segmentos externos'

        WHEN Codigo_Absentismo = 'VAC'
         AND Inicio_Absentismo < Inicio_Prenatal
            THEN N'Conservar vacaciones anteriores'

        WHEN Codigo_Absentismo = 'VAC'
         AND Fin_Absentismo > Fin_Parental
            THEN N'Conservar vacaciones posteriores'

        ELSE N'Revisión manual'

    END AS Accion_Regularizacion

INTO #Regularizacion_Cruces_Maternidad

FROM #Cruces_Maternidad_Regularizados;

-- Inspección de regularizaciones maternales

SELECT
    ID_Colaborador,
    Contrato_Absentismo,
    ID_Absentismo,
    Codigo_Absentismo,
    Inicio_Absentismo,
    Fin_Absentismo,
    Inicio_Prenatal,
    Fin_Parental,
    Inicio_Coincidencia,
    Fin_Coincidencia,
    Accion_Regularizacion

FROM #Regularizacion_Cruces_Maternidad

ORDER BY
    Codigo_Absentismo,
    ID_Colaborador,
    Inicio_Absentismo;

-- Resumen de acciones de regularización

SELECT
    Codigo_Absentismo,
    Accion_Regularizacion,

    COUNT(*) AS Total_Registros,

    SUM(
        DATEDIFF(
            DAY,
            Inicio_Coincidencia,
            Fin_Coincidencia
        ) + 1
    ) AS Dias_Corridos_Coincidentes

FROM #Regularizacion_Cruces_Maternidad

GROUP BY
    Codigo_Absentismo,
    Accion_Regularizacion

ORDER BY
    Codigo_Absentismo,
    Accion_Regularizacion;


-- Generación de segmentos conservados
-- Generación de segmentos de vacaciones
-- No cubiertos por el período maternal

DROP TABLE IF EXISTS #Segmentos_Vacaciones_Maternidad;

SELECT
    R.ID_Absentismo,
    R.ID_Solicitud_Vacaciones,
    R.Contrato_Absentismo AS ID_Contrato,
    S.Fecha_Inicio,
    S.Fecha_Fin,

    DATEDIFF(
        DAY,
        S.Fecha_Inicio,
        S.Fecha_Fin
    ) + 1 AS Dias_Corridos

INTO #Segmentos_Vacaciones_Maternidad

FROM #Regularizacion_Cruces_Maternidad AS R

CROSS APPLY
(
    VALUES
    (
        R.Inicio_Absentismo,
        DATEADD(DAY, -1, R.Inicio_Prenatal)
    ),
    (
        DATEADD(DAY, 1, R.Fin_Parental),
        R.Fin_Absentismo
    )
) AS S (Fecha_Inicio, Fecha_Fin)

WHERE R.Codigo_Absentismo = 'VAC'

    AND S.Fecha_Inicio <= S.Fecha_Fin

    AND S.Fecha_Inicio >= R.Inicio_Absentismo

    AND S.Fecha_Fin <= R.Fin_Absentismo;

-- Inspección de vacaciones conservadas

SELECT *
FROM #Segmentos_Vacaciones_Maternidad
ORDER BY ID_Contrato, Fecha_Inicio;

-- Inspección del calendario para regularización

SELECT *
FROM dbo.Calendario
WHERE Fecha BETWEEN '20230226' AND '20230227';

-- Inspección de feriados regionales

EXEC sp_help 'dbo.Feriados_Regionales';

-- Cálculo de días hábiles conservados
-- Detalle diario de vacaciones conservadas
-- Regularización por maternidad

DROP TABLE IF EXISTS #Detalle_Vacaciones_Maternidad;

SELECT
    S.ID_Absentismo,
    S.ID_Solicitud_Vacaciones,
    S.ID_Contrato,
    C.Fecha,
    H.ID_Instalacion,
    I.ID_Region,
    C.Es_Dia_Habil,

    CASE
        WHEN FR.ID_Feriado_Regional IS NOT NULL
        THEN 1
        ELSE 0
    END AS Es_Feriado_Regional,

    CASE
        WHEN C.Es_Dia_Habil = 1
            AND FR.ID_Feriado_Regional IS NULL
        THEN 1
        ELSE 0
    END AS Es_Dia_Habil_Vacaciones

INTO #Detalle_Vacaciones_Maternidad

FROM #Segmentos_Vacaciones_Maternidad AS S

INNER JOIN dbo.Calendario AS C
    ON C.Fecha BETWEEN S.Fecha_Inicio AND S.Fecha_Fin

INNER JOIN dbo.Historial_Laboral AS H
    ON H.ID_Contrato = S.ID_Contrato
    AND C.Fecha >= H.Fecha_Desde
    AND C.Fecha <= ISNULL(H.Fecha_Hasta, '99991231')

INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

LEFT JOIN dbo.Feriados_Regionales AS FR
    ON FR.ID_Region = I.ID_Region
    AND FR.Fecha = C.Fecha;

-- Inspección del detalle diario
-- Verificación de días hábiles conservados

SELECT *
FROM #Detalle_Vacaciones_Maternidad
ORDER BY ID_Contrato, Fecha;


-- Validación de cobertura del historial laboral
-- Validar integridad del detalle diario

SELECT
    S.ID_Absentismo,
    S.Fecha_Inicio,
    S.Fecha_Fin,
    S.Dias_Corridos,
    COUNT(D.Fecha) AS Dias_Registrados,
    COUNT(DISTINCT D.Fecha) AS Dias_Distintos

FROM #Segmentos_Vacaciones_Maternidad AS S

LEFT JOIN #Detalle_Vacaciones_Maternidad AS D
    ON D.ID_Absentismo = S.ID_Absentismo
    AND D.Fecha BETWEEN S.Fecha_Inicio AND S.Fecha_Fin

GROUP BY
    S.ID_Absentismo,
    S.Fecha_Inicio,
    S.Fecha_Fin,
    S.Dias_Corridos

HAVING COUNT(D.Fecha) <> S.Dias_Corridos
    OR COUNT(DISTINCT D.Fecha) <> S.Dias_Corridos;

-- Consolidación de vacaciones conservadas
-- Consolidación de segmentos efectivos

DROP TABLE IF EXISTS #Vacaciones_Maternidad_Regularizadas;

SELECT
    S.ID_Absentismo,
    S.ID_Solicitud_Vacaciones,
    S.ID_Contrato,
    S.Fecha_Inicio,
    S.Fecha_Fin,
    S.Dias_Corridos,

    SUM(D.Es_Dia_Habil_Vacaciones) AS Dias_Habiles

INTO #Vacaciones_Maternidad_Regularizadas

FROM #Segmentos_Vacaciones_Maternidad AS S

INNER JOIN #Detalle_Vacaciones_Maternidad AS D
    ON D.ID_Absentismo = S.ID_Absentismo
    AND D.Fecha BETWEEN S.Fecha_Inicio AND S.Fecha_Fin

GROUP BY
    S.ID_Absentismo,
    S.ID_Solicitud_Vacaciones,
    S.ID_Contrato,
    S.Fecha_Inicio,
    S.Fecha_Fin,
    S.Dias_Corridos

HAVING SUM(D.Es_Dia_Habil_Vacaciones) > 0;

-- Inspección del resultado

SELECT *
FROM #Vacaciones_Maternidad_Regularizadas;

-- Conciliación de vacaciones afectadas por maternidad
-- Conciliación individual de vacaciones por maternidad

DROP TABLE IF EXISTS #Restitucion_Vacaciones_Maternidad;

SELECT
    A.ID_Absentismo,
    A.ID_Solicitud_Vacaciones,
    A.ID_Contrato,
    A.Fecha_Inicio,
    A.Fecha_Fin,

    A.Dias_Habiles AS Dias_Habiles_Originales,

    ISNULL(R.Dias_Conservados, 0)
        AS Dias_Habiles_Conservados,

    A.Dias_Habiles - ISNULL(R.Dias_Conservados, 0)
        AS Dias_Habiles_Restituidos,

    ISNULL(R.Total_Segmentos, 0)
        AS Segmentos_Conservados

INTO #Restitucion_Vacaciones_Maternidad

FROM dbo.Absentismos AS A

OUTER APPLY
(
    SELECT
        SUM(V.Dias_Habiles) AS Dias_Conservados,
        COUNT(*) AS Total_Segmentos

    FROM #Vacaciones_Maternidad_Regularizadas AS V

    WHERE V.ID_Absentismo = A.ID_Absentismo

) AS R

WHERE EXISTS
(
    SELECT 1
    FROM #Cruces_Maternidad_Regularizados AS C
    WHERE C.ID_Absentismo = A.ID_Absentismo
        AND C.Codigo_Absentismo = 'VAC'
);

-- Inspección de restituciones individuales

SELECT *
FROM #Restitucion_Vacaciones_Maternidad
ORDER BY ID_Contrato, Fecha_Inicio;

-- Resumen de regularización por maternidad

SELECT
    COUNT(*) AS Registros_Afectados,

    SUM(Dias_Habiles_Originales)
        AS Dias_Originales,

    SUM(Dias_Habiles_Conservados)
        AS Dias_Conservados,

    SUM(Dias_Habiles_Restituidos)
        AS Dias_Restituidos,

    SUM(Segmentos_Conservados)
        AS Total_Segmentos,

    SUM(
        CASE
            WHEN Segmentos_Conservados = 0 THEN 1
            ELSE 0
        END
    ) AS Restituciones_Totales

FROM #Restitucion_Vacaciones_Maternidad;

-- Validación de integridad de las restituciones

SELECT *
FROM #Restitucion_Vacaciones_Maternidad

WHERE Dias_Habiles_Restituidos < 0

    OR Dias_Habiles_Conservados < 0

    OR Dias_Habiles_Conservados >
        Dias_Habiles_Originales

    OR Dias_Habiles_Originales <>
        Dias_Habiles_Conservados
        + Dias_Habiles_Restituidos;

-- Proyección previa a la actualización definitiva
-- Proyección de registros finales de absentismos

SELECT
    (
        SELECT COUNT(*)
        FROM dbo.Absentismos
    ) AS Registros_Actuales,

    (
        SELECT COUNT(*)
        FROM #Restitucion_Vacaciones_Maternidad
    ) AS Vacaciones_A_Reemplazar,

    (
        SELECT COUNT(*)
        FROM #Vacaciones_Maternidad_Regularizadas
    ) AS Segmentos_A_Insertar,

    (
        SELECT COUNT(DISTINCT ID_Absentismo)
        FROM #Cruces_Maternidad_Regularizados
        WHERE Codigo_Absentismo IN ('LMC', 'LML')
    ) AS Licencias_A_Descartar,

    (
        SELECT COUNT(*)
        FROM #Eventos_Maternales_Regularizados
    ) AS Prenatales_A_Insertar,

    (
        SELECT COUNT(*)
        FROM #Eventos_Maternales_Regularizados
        WHERE Dias_Prorroga_Prenatal > 0
    ) AS Prorrogas_A_Insertar,

    (
        SELECT COUNT(*)
        FROM #Eventos_Maternales_Regularizados
    ) AS Postnatales_A_Insertar,

    (
        SELECT COUNT(*)
        FROM #Eventos_Maternales_Regularizados
    ) AS Parentales_A_Insertar;


-- Consolidación de registros maternales
-- Consolidación de absentismos maternales

DROP TABLE IF EXISTS #Absentismos_Maternales;

SELECT
    E.ID_Contrato,
    E.ID_Colaborador,
    E.Fecha_Parto,
    V.Codigo_Absentismo,
    V.Fecha_Inicio,
    V.Fecha_Fin,

    DATEDIFF(
        DAY,
        V.Fecha_Inicio,
        V.Fecha_Fin
    ) + 1 AS Dias_Corridos,

    V.Es_Planificado,
    V.Origen_Registro

INTO #Absentismos_Maternales

FROM #Eventos_Maternales_Regularizados AS E

CROSS APPLY
(
    VALUES
    (
        'PRE',
        E.Inicio_Prenatal,
        E.Fin_Prenatal,
        1,
        N'Licencia'
    ),
    (
        'PREP',
        E.Inicio_Prorroga,
        E.Fin_Prorroga,
        0,
        N'Licencia'
    ),
    (
        'POST',
        E.Inicio_Postnatal,
        E.Fin_Postnatal,
        0,
        N'Licencia'
    ),
    (
        'PPP',
        E.Inicio_Parental,
        E.Fin_Parental,
        1,
        N'Automático'
    )

) AS V
(
    Codigo_Absentismo,
    Fecha_Inicio,
    Fecha_Fin,
    Es_Planificado,
    Origen_Registro
)

WHERE V.Fecha_Inicio IS NOT NULL
    AND V.Fecha_Fin IS NOT NULL;

-- Inspección de registros maternales

SELECT *
FROM #Absentismos_Maternales
ORDER BY ID_Colaborador, Fecha_Inicio;

-- Resumen de absentismos maternales

SELECT
    Codigo_Absentismo,

    COUNT(*) AS Total_Registros,

    COUNT(DISTINCT ID_Colaborador)
        AS Total_Colaboradoras,

    SUM(Dias_Corridos) AS Total_Dias,

    MIN(Dias_Corridos) AS Minimo_Dias,

    MAX(Dias_Corridos) AS Maximo_Dias

FROM #Absentismos_Maternales

GROUP BY Codigo_Absentismo

ORDER BY Codigo_Absentismo;

-- Auditoría de superposiciones entre registros maternales

SELECT
    A.ID_Colaborador,
    A.ID_Contrato,

    A.Codigo_Absentismo AS Tipo_1,
    A.Fecha_Inicio AS Inicio_1,
    A.Fecha_Fin AS Fin_1,

    B.Codigo_Absentismo AS Tipo_2,
    B.Fecha_Inicio AS Inicio_2,
    B.Fecha_Fin AS Fin_2

FROM #Absentismos_Maternales AS A

INNER JOIN #Absentismos_Maternales AS B
    ON A.ID_Colaborador = B.ID_Colaborador

    AND
    (
        A.Fecha_Inicio < B.Fecha_Inicio

        OR
        (
            A.Fecha_Inicio = B.Fecha_Inicio
            AND A.Codigo_Absentismo < B.Codigo_Absentismo
        )
    )

    AND A.Fecha_Inicio <= B.Fecha_Fin

    AND B.Fecha_Inicio <= A.Fecha_Fin;

-- Control adicional de trazabilidad
-- Identificación de solicitudes de vacaciones
-- relacionadas con licencias que serán descartadas

SELECT DISTINCT
    A.ID_Absentismo,
    A.ID_Contrato,

    A.Fecha_Inicio AS Inicio_Licencia,
    A.Fecha_Fin AS Fin_Licencia,

    SV.ID_Solicitud_Vacaciones,

    SV.Fecha_Inicio AS Inicio_Vacaciones,
    SV.Fecha_Fin AS Fin_Vacaciones,

    SV.Dias_Habiles_Solicitados

FROM dbo.Absentismos AS A

INNER JOIN dbo.Solicitudes_Vacaciones AS SV
    ON A.ID_Contrato = SV.ID_Contrato

    AND A.Fecha_Inicio <= SV.Fecha_Fin

    AND SV.Fecha_Inicio <= A.Fecha_Fin

WHERE EXISTS
(
    SELECT 1
    FROM #Cruces_Maternidad_Regularizados AS C

    WHERE C.ID_Absentismo = A.ID_Absentismo

        AND C.Codigo_Absentismo IN ('LMC', 'LML')
);

-- Respaldo previo a la regularización
-- Respaldo de absentismos afectados por maternidad

DROP TABLE IF EXISTS #Respaldo_Absentismos_Maternidad;

SELECT A.*

INTO #Respaldo_Absentismos_Maternidad

FROM dbo.Absentismos AS A

WHERE EXISTS
(
    SELECT 1
    FROM #Cruces_Maternidad_Regularizados AS C

    WHERE C.ID_Absentismo = A.ID_Absentismo
);

-- Verificación del respaldo

SELECT
    TA.Codigo_Absentismo,
    COUNT(*) AS Registros_Respaldados

FROM #Respaldo_Absentismos_Maternidad AS R

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON R.ID_Tipo_Absentismo =
       TA.ID_Tipo_Absentismo

GROUP BY TA.Codigo_Absentismo;

-- Verificación previa de restricciones
-- Inspección de restricciones de absentismos

SELECT
    name AS Nombre_Restriccion,
    definition AS Definicion,
    is_disabled AS Deshabilitada

FROM sys.check_constraints

WHERE parent_object_id =
    OBJECT_ID('dbo.Absentismos')

ORDER BY name;


-- Regularización definitiva de absentismos maternales

SET XACT_ABORT ON;

BEGIN TRY

    IF @@TRANCOUNT <> 0
        THROW 50001, N'Existe una transacción abierta.', 1;

    BEGIN TRANSACTION;

    DECLARE @EliminadosMat INT;
    DECLARE @VacacionesMat INT;
    DECLARE @MaternalesMat INT;
    DECLARE @SQLMat NVARCHAR(MAX);
    DECLARE @ColumnaDiasMat NVARCHAR(50);
    DECLARE @ValorDiasMat NVARCHAR(50);

    -- 1. Verificar condiciones iniciales

    IF (SELECT COUNT(*) FROM dbo.Absentismos) <> 2472
        THROW 50002, N'Total inicial inesperado.', 1;

    IF (SELECT COUNT(*)
        FROM #Respaldo_Absentismos_Maternidad) <> 11
        THROW 50003, N'Respaldo incompleto.', 1;

    IF (SELECT COUNT(*)
        FROM #Absentismos_Maternales) <> 46
        THROW 50004, N'Total maternal inesperado.', 1;

    -- Identificar si Dias_Corridos es calculado

    SET @ColumnaDiasMat = N'';
    SET @ValorDiasMat = N'';

    IF COLUMNPROPERTY(
        OBJECT_ID('dbo.Absentismos'),
        'Dias_Corridos',
        'IsComputed'
    ) = 0
    BEGIN
        SET @ColumnaDiasMat = N', Dias_Corridos';
        SET @ValorDiasMat = N', S.Dias_Corridos';
    END;

    -- 2. Eliminar únicamente los registros
    -- sintéticos previamente respaldados

    DELETE A
    FROM dbo.Absentismos AS A

    INNER JOIN #Respaldo_Absentismos_Maternidad AS R
        ON A.ID_Absentismo = R.ID_Absentismo;

    SET @EliminadosMat = @@ROWCOUNT;

    IF @EliminadosMat <> 11
        THROW 50005, N'Cantidad eliminada incorrecta.', 1;

    -- 3. Insertar vacaciones conservadas

    SET @SQLMat = N'
        INSERT INTO dbo.Absentismos
        (
            ID_Contrato,
            ID_Tipo_Absentismo,
            Fecha_Inicio,
            Fecha_Fin,
            Dias_Habiles,
            Horas_Absentismo,
            Es_Planificado,
            Origen_Registro,
            ID_Solicitud_Vacaciones'
            + @ColumnaDiasMat + N'
        )

        SELECT
            S.ID_Contrato,
            R.ID_Tipo_Absentismo,
            S.Fecha_Inicio,
            S.Fecha_Fin,
            S.Dias_Habiles,
            NULL,
            R.Es_Planificado,
            R.Origen_Registro,
            S.ID_Solicitud_Vacaciones'
            + @ValorDiasMat + N'

        FROM #Vacaciones_Maternidad_Regularizadas AS S

        INNER JOIN #Respaldo_Absentismos_Maternidad AS R
            ON S.ID_Absentismo = R.ID_Absentismo;

        SET @Filas = @@ROWCOUNT;';

    EXEC sp_executesql
        @SQLMat,
        N'@Filas INT OUTPUT',
        @Filas = @VacacionesMat OUTPUT;

    IF @VacacionesMat <> 1
        THROW 50006, N'Segmentos incorrectos.', 1;

    -- 4. Insertar absentismos maternales

    SET @SQLMat = N'
        INSERT INTO dbo.Absentismos
        (
            ID_Contrato,
            ID_Tipo_Absentismo,
            Fecha_Inicio,
            Fecha_Fin,
            Dias_Habiles,
            Horas_Absentismo,
            Es_Planificado,
            Origen_Registro,
            ID_Solicitud_Vacaciones'
            + @ColumnaDiasMat + N'
        )

        SELECT
            S.ID_Contrato,
            TA.ID_Tipo_Absentismo,
            S.Fecha_Inicio,
            S.Fecha_Fin,
            NULL,
            NULL,
            S.Es_Planificado,
            S.Origen_Registro,
            NULL'
            + @ValorDiasMat + N'

        FROM #Absentismos_Maternales AS S

        INNER JOIN dbo.Tipos_Absentismo AS TA
            ON S.Codigo_Absentismo =
               TA.Codigo_Absentismo;

        SET @Filas = @@ROWCOUNT;';

    EXEC sp_executesql
        @SQLMat,
        N'@Filas INT OUTPUT',
        @Filas = @MaternalesMat OUTPUT;

    IF @MaternalesMat <> 46
        THROW 50007, N'Inserción maternal incompleta.', 1;

    -- 5. Verificar superposiciones definitivas

    IF EXISTS
    (
        SELECT 1
        FROM dbo.Absentismos AS A

        INNER JOIN dbo.Absentismos AS B
            ON A.ID_Contrato = B.ID_Contrato
            AND A.ID_Absentismo < B.ID_Absentismo
            AND A.Fecha_Inicio <= B.Fecha_Fin
            AND B.Fecha_Inicio <= A.Fecha_Fin
    )
        THROW 50008, N'Existen absentismos superpuestos.', 1;

    -- 6. Validar total definitivo

    IF (SELECT COUNT(*) FROM dbo.Absentismos) <> 2508
        THROW 50009, N'Total definitivo incorrecto.', 1;

    -- 7. Confirmar transacción

    COMMIT TRANSACTION;

    SELECT
        N'Transacción exitosa' AS Resultado,
        @EliminadosMat AS Registros_Eliminados,
        @VacacionesMat AS Vacaciones_Conservadas,
        @MaternalesMat AS Maternales_Insertados,
        (SELECT COUNT(*) FROM dbo.Absentismos)
            AS Total_Absentismos;

END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- Distribución definitiva de absentismos
-- Distribución de absentismos después de maternidad

SELECT
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo,

    COUNT(*) AS Total_Registros,

    COUNT(DISTINCT A.ID_Contrato)
        AS Total_Contratos,

    SUM(A.Dias_Corridos)
        AS Total_Dias_Corridos,

    SUM(A.Dias_Habiles)
        AS Total_Dias_Habiles

FROM dbo.Absentismos AS A

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo =
       TA.ID_Tipo_Absentismo

GROUP BY
    TA.Codigo_Absentismo,
    TA.Nombre_Absentismo

ORDER BY TA.Codigo_Absentismo;

-- Conciliación definitiva de vacaciones
-- Después de licencias médicas y maternales

;WITH Solicitudes AS
(
    SELECT
        SUM(Dias_Habiles_Solicitados)
            AS Dias_Solicitados

    FROM dbo.Solicitudes_Vacaciones
),

Vacaciones AS
(
    SELECT
        SUM(A.Dias_Habiles)
            AS Dias_Disfrutados

    FROM dbo.Absentismos AS A

    INNER JOIN dbo.Tipos_Absentismo AS TA
        ON A.ID_Tipo_Absentismo =
           TA.ID_Tipo_Absentismo

    WHERE TA.Codigo_Absentismo = 'VAC'
)

SELECT
    S.Dias_Solicitados,
    V.Dias_Disfrutados,

    S.Dias_Solicitados - V.Dias_Disfrutados
        AS Dias_Restituidos,

    208 AS Restituidos_Licencias_Medicas,

    93 AS Restituidos_Maternidad,

    S.Dias_Solicitados
        - V.Dias_Disfrutados
        - 208
        - 93 AS Diferencia_Conciliacion,

    CASE
        WHEN S.Dias_Solicitados
             - V.Dias_Disfrutados = 301
        THEN N'Conciliación correcta'
        ELSE N'Requiere revisión'
    END AS Resultado_Validacion

FROM Solicitudes AS S

CROSS JOIN Vacaciones AS V;

-- Auditoría final de integridad
-- Validación de solapamientos entre absentismos
-- Auditoría global de solapamientos

SELECT
    C1.ID_Colaborador,
    A.ID_Absentismo AS ID_Absentismo_1,
    TA.Codigo_Absentismo AS Tipo_1,
    A.Fecha_Inicio AS Inicio_1,
    A.Fecha_Fin AS Fin_1,

    B.ID_Absentismo AS ID_Absentismo_2,
    TB.Codigo_Absentismo AS Tipo_2,
    B.Fecha_Inicio AS Inicio_2,
    B.Fecha_Fin AS Fin_2

FROM dbo.Absentismos AS A

INNER JOIN dbo.Contratos AS C1
    ON A.ID_Contrato = C1.ID_Contrato

INNER JOIN dbo.Contratos AS C2
    ON C1.ID_Colaborador = C2.ID_Colaborador

INNER JOIN dbo.Absentismos AS B
    ON C2.ID_Contrato = B.ID_Contrato
    AND A.ID_Absentismo < B.ID_Absentismo

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo = TA.ID_Tipo_Absentismo

INNER JOIN dbo.Tipos_Absentismo AS TB
    ON B.ID_Tipo_Absentismo = TB.ID_Tipo_Absentismo

WHERE A.Fecha_Inicio <= B.Fecha_Fin
    AND B.Fecha_Inicio <= A.Fecha_Fin;

-- Validación de duración y vigencia contractual
-- Auditoría de fechas y duración

SELECT
    A.ID_Absentismo,
    A.ID_Contrato,
    TA.Codigo_Absentismo,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo,
    A.Fecha_Inicio,
    A.Fecha_Fin,
    A.Dias_Corridos

FROM dbo.Absentismos AS A

INNER JOIN dbo.Contratos AS C
    ON A.ID_Contrato = C.ID_Contrato

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo = TA.ID_Tipo_Absentismo

WHERE A.Fecha_Inicio > A.Fecha_Fin

    OR A.Fecha_Inicio < C.Fecha_Ingreso

    OR (
        C.Fecha_Termino_Efectivo IS NOT NULL
        AND A.Fecha_Fin > C.Fecha_Termino_Efectivo
    )

    OR A.Dias_Corridos <>
        DATEDIFF(DAY, A.Fecha_Inicio, A.Fecha_Fin) + 1;

-- Validación del postnatal parental automático
-- Validación de continuidad POST - PPP

SELECT
    A.ID_Contrato,
    A.ID_Absentismo AS ID_Postnatal,
    A.Fecha_Inicio AS Inicio_Postnatal,
    A.Fecha_Fin AS Fin_Postnatal,
    COUNT(B.ID_Absentismo) AS Parentales_Validos

FROM dbo.Absentismos AS A

INNER JOIN dbo.Tipos_Absentismo AS TA
    ON A.ID_Tipo_Absentismo = TA.ID_Tipo_Absentismo

LEFT JOIN dbo.Absentismos AS B
    ON A.ID_Contrato = B.ID_Contrato

    AND B.ID_Tipo_Absentismo = 11

    AND B.Fecha_Inicio =
        DATEADD(DAY, 1, A.Fecha_Fin)

    AND B.Fecha_Fin =
        DATEADD(DAY, 84, A.Fecha_Fin)

    AND B.Dias_Corridos = 84

    AND B.Origen_Registro = N'Automático'

WHERE TA.Codigo_Absentismo = 'POST'

GROUP BY
    A.ID_Contrato,
    A.ID_Absentismo,
    A.Fecha_Inicio,
    A.Fecha_Fin

HAVING COUNT(B.ID_Absentismo) <> 1;

-- Validación de duplicados exactos
-- Auditoría de registros duplicados

SELECT
    ID_Contrato,
    ID_Tipo_Absentismo,
    Fecha_Inicio,
    Fecha_Fin,
    COUNT(*) AS Cantidad

FROM dbo.Absentismos

GROUP BY
    ID_Contrato,
    ID_Tipo_Absentismo,
    Fecha_Inicio,
    Fecha_Fin

HAVING COUNT(*) > 1;

-- Preparación de ausencias y permisos
-- Inspección de estructura de turnos programados

EXEC sp_help 'dbo.Turnos_Programados';

-- Inspección de turnos programados

SELECT TOP (30) *
FROM dbo.Turnos_Programados;


-- Revisión de tipos de absentismo pendientes

SELECT *
FROM dbo.Tipos_Absentismo
WHERE Codigo_Absentismo IN
(
    'AI',
    'PCG',
    'PSG',
    'PL'
)
ORDER BY ID_Tipo_Absentismo;

-- Inspección de turnos programados

SELECT TOP (30) *
FROM dbo.Turnos_Programados
ORDER BY ID_Contrato, Fecha;

-- Distribución de jornadas programadas

SELECT
    YEAR(Fecha) AS Anio,

    COUNT(*) AS Total_Registros,

    SUM(
        CASE
            WHEN Horas_Programadas > 0 THEN 1
            ELSE 0
        END
    ) AS Dias_Programados,

    SUM(CAST(Es_Descanso AS INT))
        AS Dias_Descanso,

    SUM(CAST(Es_Feriado_No_Trabajado AS INT))
        AS Feriados_No_Trabajados,

    SUM(Horas_Programadas)
        AS Total_Horas_Programadas

FROM dbo.Turnos_Programados

WHERE Fecha <= '20261216'

GROUP BY YEAR(Fecha)

ORDER BY Anio;

-- Inspección de permisos pendientes
-- Revisión del catálogo de absentismos pendientes

SELECT *
FROM dbo.Tipos_Absentismo

WHERE Codigo_Absentismo IN
(
    'AI',
    'PCG',
    'PSG',
    'PL'
)

ORDER BY ID_Tipo_Absentismo;

-- Identificación de jornadas disponibles
-- Identificación de jornadas disponibles para absentismos

DROP TABLE IF EXISTS #Jornadas_Disponibles_Absentismos;

SELECT
    T.ID_Turno,
    T.ID_Contrato,
    C.ID_Colaborador,
    T.ID_Historial,
    T.ID_Patron,
    T.Fecha,
    YEAR(T.Fecha) AS Anio,
    MONTH(T.Fecha) AS Mes,
    T.Horas_Programadas

INTO #Jornadas_Disponibles_Absentismos

FROM dbo.Turnos_Programados AS T

INNER JOIN dbo.Contratos AS C
    ON T.ID_Contrato = C.ID_Contrato

WHERE T.Horas_Programadas > 0

    AND T.Es_Descanso = 0

    AND T.Es_Feriado_No_Trabajado = 0

    AND T.Fecha <= '20261216'

    AND T.Fecha >= C.Fecha_Ingreso

    AND T.Fecha <= ISNULL(
        C.Fecha_Termino_Efectivo,
        '20261216'
    )

    AND NOT EXISTS
    (
        SELECT 1
        FROM dbo.Absentismos AS A

        INNER JOIN dbo.Contratos AS CA
            ON A.ID_Contrato = CA.ID_Contrato

        WHERE CA.ID_Colaborador = C.ID_Colaborador

            AND T.Fecha BETWEEN
                A.Fecha_Inicio AND A.Fecha_Fin
    );

-- Inspección de jornadas disponibles
SELECT TOP (50) *
FROM #Jornadas_Disponibles_Absentismos
ORDER BY ID_Contrato, Fecha;

-- Resumen de disponibilidad anual
SELECT
    Anio,

    COUNT(DISTINCT ID_Colaborador)
        AS Total_Colaboradores,

    COUNT(DISTINCT ID_Contrato)
        AS Total_Contratos,

    COUNT(*) AS Jornadas_Disponibles,

    SUM(Horas_Programadas)
        AS Horas_Disponibles

FROM #Jornadas_Disponibles_Absentismos

GROUP BY Anio

ORDER BY Anio;

-- Verificar la tabla temporal
SELECT
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles
FROM #Jornadas_Disponibles_Absentismos;

SELECT TOP (10) *
FROM #Jornadas_Disponibles_Absentismos;

-- Consultar estructura de la tabla de absentismos

EXEC sp_help 'dbo.Absentismos';

-- Verificar catálogo de tipos de absentismo

SELECT *
FROM dbo.Tipos_Absentismo
ORDER BY ID_Tipo_Absentismo;

-- Distribución de absentismos existentes

SELECT
    ID_Tipo_Absentismo,
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Corridos) AS Total_Dias_Corridos,
    SUM(Dias_Habiles) AS Total_Dias_Habiles,
    SUM(Horas_Absentismo) AS Total_Horas
FROM dbo.Absentismos
GROUP BY ID_Tipo_Absentismo
ORDER BY ID_Tipo_Absentismo;


-- Generación de candidatos para ausencias injustificadas

DROP TABLE IF EXISTS #Candidatos_AI;

SELECT TOP (1557)
    ID_Turno,
    ID_Contrato,
    ID_Colaborador,
    ID_Historial,
    ID_Patron,
    Fecha AS Fecha_Inicio,
    Anio,
    Mes,
    Horas_Programadas,
    ABS(CONVERT(BIGINT, CHECKSUM(NEWID()))) % 100
        AS Valor_Aleatorio
INTO #Candidatos_AI
FROM #Jornadas_Disponibles_Absentismos
ORDER BY NEWID();


-- Asignar duración del evento

ALTER TABLE #Candidatos_AI
ADD Duracion_Objetivo INT;


UPDATE #Candidatos_AI
SET Duracion_Objetivo =
    CASE
        WHEN Valor_Aleatorio < 70 THEN 1
        WHEN Valor_Aleatorio < 90 THEN 2
        ELSE 3
    END;

-- Validar distribución de eventos candidatos

SELECT
    Duracion_Objetivo,
    COUNT(*) AS Total_Eventos,
    SUM(Duracion_Objetivo) AS Jornadas_Objetivo
FROM #Candidatos_AI
GROUP BY Duracion_Objetivo
ORDER BY Duracion_Objetivo;


-- Validar muestra de candidatos

SELECT TOP (20) *
FROM #Candidatos_AI
ORDER BY ID_Contrato, Fecha_Inicio;

-- Construcción de eventos de ausencia injustificada
-- Construcción del detalle de jornadas por evento AI

DROP TABLE IF EXISTS #Detalle_AI;

SELECT
    C.ID_Turno AS ID_Evento_Candidato,
    C.ID_Contrato,
    C.ID_Colaborador,
    C.Fecha_Inicio,
    C.Duracion_Objetivo,
    J.ID_Turno,
    J.Fecha,
    J.Horas_Programadas
INTO #Detalle_AI
FROM #Candidatos_AI AS C

INNER JOIN #Jornadas_Disponibles_Absentismos AS J
    ON J.ID_Contrato = C.ID_Contrato
    AND J.ID_Colaborador = C.ID_Colaborador
    AND J.Fecha BETWEEN C.Fecha_Inicio
        AND DATEADD(
            DAY,
            C.Duracion_Objetivo - 1,
            C.Fecha_Inicio
        )

WHERE J.Horas_Programadas > 0;

-- Consolidar eventos completos
-- Consolidación de eventos completos

DROP TABLE IF EXISTS #Eventos_AI;

SELECT
    D.ID_Evento_Candidato,
    D.ID_Contrato,
    D.ID_Colaborador,
    MIN(D.Fecha) AS Fecha_Inicio,
    MAX(D.Fecha) AS Fecha_Fin,
    COUNT(*) AS Dias_Habiles,
    SUM(D.Horas_Programadas) AS Horas_Absentismo
INTO #Eventos_AI
FROM #Detalle_AI AS D

WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Absentismos AS A
    WHERE A.ID_Contrato = D.ID_Contrato
      AND D.Fecha BETWEEN A.Fecha_Inicio
                      AND A.Fecha_Fin
)

GROUP BY
    D.ID_Evento_Candidato,
    D.ID_Contrato,
    D.ID_Colaborador,
    D.Duracion_Objetivo

HAVING COUNT(*) = D.Duracion_Objetivo
   AND COUNT(DISTINCT D.Fecha) = D.Duracion_Objetivo;

-- Validar eventos completos
-- Distribución de eventos completos

SELECT
    Dias_Habiles,
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Habiles) AS Total_Jornadas,
    SUM(Horas_Absentismo) AS Total_Horas
FROM #Eventos_AI
GROUP BY Dias_Habiles
ORDER BY Dias_Habiles;


-- Resumen general

SELECT
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Habiles) AS Total_Jornadas,
    SUM(Horas_Absentismo) AS Total_Horas,
    CAST(
        SUM(Dias_Habiles) * 100.0 /
        NULLIF(
            (SELECT COUNT(*)
             FROM #Jornadas_Disponibles_Absentismos),
            0
        )
        AS DECIMAL(8,4)
    ) AS Tasa_AI_Porcentual
FROM #Eventos_AI;


-- Revisar muestra de eventos

SELECT TOP (20) *
FROM #Eventos_AI
ORDER BY ID_Contrato, Fecha_Inicio;


-- Detectar superposiciones entre eventos AI

SELECT
    A.ID_Colaborador,
    A.ID_Contrato,
    A.ID_Evento_Candidato AS Evento_1,
    A.Fecha_Inicio AS Inicio_Evento_1,
    A.Fecha_Fin AS Fin_Evento_1,
    B.ID_Evento_Candidato AS Evento_2,
    B.Fecha_Inicio AS Inicio_Evento_2,
    B.Fecha_Fin AS Fin_Evento_2

FROM #Eventos_AI AS A

INNER JOIN #Eventos_AI AS B
    ON A.ID_Colaborador = B.ID_Colaborador
    AND A.ID_Evento_Candidato < B.ID_Evento_Candidato
    AND A.Fecha_Inicio <= B.Fecha_Fin
    AND A.Fecha_Fin >= B.Fecha_Inicio

ORDER BY
    A.ID_Colaborador,
    A.Fecha_Inicio;

-- Validar duración y horas
-- Detectar inconsistencias en los eventos AI

SELECT *
FROM #Eventos_AI
WHERE Dias_Habiles IS NULL
   OR Dias_Habiles NOT BETWEEN 1 AND 3
   OR Fecha_Inicio IS NULL
   OR Fecha_Fin IS NULL
   OR Fecha_Fin < Fecha_Inicio
   OR Dias_Habiles <>
      DATEDIFF(DAY, Fecha_Inicio, Fecha_Fin) + 1
   OR Horas_Absentismo IS NULL
   OR Horas_Absentismo <= 0;


-- Depurar superposiciones
-- Eliminar eventos contenidos en otros eventos AI

DELETE B
FROM #Eventos_AI AS B

WHERE EXISTS (
    SELECT 1
    FROM #Eventos_AI AS A
    WHERE A.ID_Colaborador = B.ID_Colaborador
      AND A.ID_Contrato = B.ID_Contrato
      AND A.ID_Evento_Candidato <> B.ID_Evento_Candidato
      AND A.Fecha_Inicio <= B.Fecha_Inicio
      AND A.Fecha_Fin >= B.Fecha_Fin
      AND A.Dias_Habiles > B.Dias_Habiles
);

-- Validar depuración
-- Verificar que no existan superposiciones

SELECT
    COUNT(*) AS Total_Superposiciones
FROM #Eventos_AI AS A

INNER JOIN #Eventos_AI AS B
    ON A.ID_Colaborador = B.ID_Colaborador
    AND A.ID_Evento_Candidato < B.ID_Evento_Candidato
    AND A.Fecha_Inicio <= B.Fecha_Fin
    AND A.Fecha_Fin >= B.Fecha_Inicio;


-- Resumen de eventos depurados

SELECT
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Habiles) AS Total_Jornadas,
    SUM(Horas_Absentismo) AS Total_Horas
FROM #Eventos_AI;

-- Consultar estructura de contratos

EXEC sp_help 'dbo.Contratos';


-- Validar vigencia contractual
-- Validar vigencia contractual de los eventos AI

SELECT
    E.*,
    C.Fecha_Ingreso,
    C.Fecha_Vencimiento_Pactado,
    C.Fecha_Termino_Efectivo

FROM #Eventos_AI AS E

LEFT JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato

WHERE C.ID_Contrato IS NULL

   OR E.ID_Colaborador <> C.ID_Colaborador

   OR E.Fecha_Inicio < C.Fecha_Ingreso

   OR (
       C.Fecha_Termino_Efectivo IS NOT NULL
       AND E.Fecha_Fin > C.Fecha_Termino_Efectivo
   );

-- Validación final contra absentismos existentes
-- Validar superposiciones con absentismos existentes

SELECT
    E.ID_Evento_Candidato,
    E.ID_Colaborador,
    E.ID_Contrato,
    E.Fecha_Inicio AS Inicio_AI,
    E.Fecha_Fin AS Fin_AI,
    A.ID_Absentismo,
    A.ID_Tipo_Absentismo,
    A.Fecha_Inicio AS Inicio_Existente,
    A.Fecha_Fin AS Fin_Existente

FROM #Eventos_AI AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Colaborador = C.ID_Colaborador

INNER JOIN dbo.Absentismos AS A
    ON C.ID_Contrato = A.ID_Contrato
    AND E.Fecha_Inicio <= A.Fecha_Fin
    AND E.Fecha_Fin >= A.Fecha_Inicio;

-- INSERT definitivo de ausencias injustificadas
-- Inserción definitiva de ausencias injustificadas

INSERT INTO dbo.Absentismos (
    ID_Contrato,
    ID_Tipo_Absentismo,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles,
    Horas_Absentismo,
    Es_Planificado,
    Origen_Registro,
    ID_Solicitud_Vacaciones
)

SELECT
    E.ID_Contrato,
    4,
    E.Fecha_Inicio,
    E.Fecha_Fin,
    E.Dias_Habiles,
    E.Horas_Absentismo,
    0,
    N'Control de asistencia',
    NULL

FROM #Eventos_AI AS E

WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Absentismos AS A

    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato

    WHERE C.ID_Colaborador = E.ID_Colaborador
      AND E.Fecha_Inicio <= A.Fecha_Fin
      AND E.Fecha_Fin >= A.Fecha_Inicio
);

SELECT @@ROWCOUNT AS Eventos_AI_Insertados;

-- Validar registros insertados
-- Validar ausencias injustificadas registradas

SELECT
    ID_Tipo_Absentismo,
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Corridos) AS Total_Dias_Corridos,
    SUM(Dias_Habiles) AS Total_Dias_Habiles,
    SUM(Horas_Absentismo) AS Total_Horas

FROM dbo.Absentismos

WHERE ID_Tipo_Absentismo = 4

GROUP BY ID_Tipo_Absentismo;

-- Actualizar jornadas disponibles
-- Retirar jornadas ocupadas por ausencias injustificadas

DELETE J
FROM #Jornadas_Disponibles_Absentismos AS J

WHERE EXISTS (
    SELECT 1
    FROM dbo.Absentismos AS A

    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato

    WHERE A.ID_Tipo_Absentismo = 4
      AND C.ID_Colaborador = J.ID_Colaborador
      AND J.Fecha BETWEEN A.Fecha_Inicio
                      AND A.Fecha_Fin
);

SELECT @@ROWCOUNT AS Jornadas_Retiradas;


-- Verificar disponibilidad restante

SELECT
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles
FROM #Jornadas_Disponibles_Absentismos;

--Proyección de eventos PCG
-- Proyección de permisos con goce de sueldo

SELECT
    Anio,
    COUNT(*) AS Jornadas_Disponibles,
    COUNT(DISTINCT ID_Colaborador)
        AS Colaboradores_Disponibles,
    CAST(
        ROUND(COUNT(*) * 0.003, 0)
        AS INT
    ) AS Eventos_PCG_Objetivo

FROM #Jornadas_Disponibles_Absentismos

GROUP BY Anio
ORDER BY Anio;


-- Generación de candidatos PCG
-- Máximo cinco jornadas por colaborador y año

DROP TABLE IF EXISTS #Candidatos_PCG;

;WITH Jornadas_Unicas AS (

    SELECT
        J.*,
        ROW_NUMBER() OVER (
            PARTITION BY ID_Colaborador, Fecha
            ORDER BY ID_Turno
        ) AS Orden_Fecha

    FROM #Jornadas_Disponibles_Absentismos AS J

    WHERE Horas_Programadas > 0
),

Jornadas_Ordenadas AS (

    SELECT
        ID_Turno,
        ID_Contrato,
        ID_Colaborador,
        ID_Historial,
        ID_Patron,
        Fecha,
        Anio,
        Mes,
        Horas_Programadas,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Colaborador, Anio
            ORDER BY NEWID()
        ) AS Orden_Permiso

    FROM Jornadas_Unicas
    WHERE Orden_Fecha = 1
)

SELECT *
INTO #Candidatos_PCG
FROM Jornadas_Ordenadas
WHERE Orden_Permiso <= 5;

-- Validar cantidad de candidatos por año

SELECT
    Anio,
    COUNT(*) AS Total_Candidatos,
    COUNT(DISTINCT ID_Colaborador)
        AS Total_Colaboradores,
    SUM(Horas_Programadas) AS Total_Horas

FROM #Candidatos_PCG

GROUP BY Anio
ORDER BY Anio;


-- Validar límite anual del beneficio

SELECT
    ID_Colaborador,
    Anio,
    COUNT(*) AS Dias_Permiso

FROM #Candidatos_PCG

GROUP BY ID_Colaborador, Anio
HAVING COUNT(*) > 5;

-- Generar eventos definitivos PCG
DROP TABLE IF EXISTS #Eventos_PCG;

;WITH Objetivos_Anuales AS (

    SELECT
        Anio,
        CAST(
            ROUND(COUNT(*) * 0.003, 0)
            AS INT
        ) AS Eventos_Objetivo

    FROM #Jornadas_Disponibles_Absentismos
    GROUP BY Anio
),

Seleccion_Aleatoria AS (

    SELECT
        C.*,

        ROW_NUMBER() OVER (
            PARTITION BY C.Anio
            ORDER BY NEWID()
        ) AS Orden_Seleccion

    FROM #Candidatos_PCG AS C
)

SELECT
    S.ID_Turno AS ID_Evento_Candidato,
    S.ID_Contrato,
    S.ID_Colaborador,
    S.Fecha AS Fecha_Inicio,
    S.Fecha AS Fecha_Fin,
    S.Anio,
    1 AS Dias_Habiles,
    S.Horas_Programadas AS Horas_Absentismo

INTO #Eventos_PCG

FROM Seleccion_Aleatoria AS S

INNER JOIN Objetivos_Anuales AS O
    ON S.Anio = O.Anio

WHERE S.Orden_Seleccion <= O.Eventos_Objetivo;

-- Validar distribución definitiva
-- Resumen anual de eventos PCG

SELECT
    Anio,
    COUNT(*) AS Total_Eventos,
    COUNT(DISTINCT ID_Colaborador)
        AS Total_Colaboradores,
    SUM(Dias_Habiles) AS Total_Jornadas,
    SUM(Horas_Absentismo) AS Total_Horas

FROM #Eventos_PCG

GROUP BY Anio
ORDER BY Anio;


-- Resumen general

SELECT
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Habiles) AS Total_Jornadas,
    SUM(Horas_Absentismo) AS Total_Horas

FROM #Eventos_PCG;


-- Validar límite anual de cinco días

SELECT
    ID_Colaborador,
    Anio,
    SUM(Dias_Habiles) AS Dias_Utilizados

FROM #Eventos_PCG

GROUP BY ID_Colaborador, Anio
HAVING SUM(Dias_Habiles) > 5;

-- Validaciones previas a la inserción
-- Validar vigencia contractual de los eventos PCG

SELECT
    E.*,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo

FROM #Eventos_PCG AS E

LEFT JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato

WHERE C.ID_Contrato IS NULL
    OR E.ID_Colaborador <> C.ID_Colaborador
    OR E.Fecha_Inicio < C.Fecha_Ingreso
    OR (
        C.Fecha_Termino_Efectivo IS NOT NULL
        AND E.Fecha_Fin > C.Fecha_Termino_Efectivo
    );

-- Validar duración y horas programadas
-- Validar duración y horas de los eventos PCG

SELECT
    E.*,
    J.Horas_Programadas

FROM #Eventos_PCG AS E

LEFT JOIN #Jornadas_Disponibles_Absentismos AS J
    ON E.ID_Evento_Candidato = J.ID_Turno
    AND E.ID_Contrato = J.ID_Contrato
    AND E.ID_Colaborador = J.ID_Colaborador
    AND E.Fecha_Inicio = J.Fecha

WHERE J.ID_Turno IS NULL
    OR E.Fecha_Inicio IS NULL
    OR E.Fecha_Fin IS NULL
    OR E.Fecha_Inicio <> E.Fecha_Fin
    OR E.Dias_Habiles IS NULL
    OR E.Dias_Habiles <> 1
    OR E.Horas_Absentismo IS NULL
    OR E.Horas_Absentismo <= 0
    OR E.Horas_Absentismo <> J.Horas_Programadas;

 -- Validar superposiciones entre eventos PCG
 -- Detectar superposiciones entre permisos PCG

SELECT
    A.ID_Colaborador,
    A.ID_Evento_Candidato AS Evento_1,
    A.Fecha_Inicio AS Fecha_Evento_1,
    B.ID_Evento_Candidato AS Evento_2,
    B.Fecha_Inicio AS Fecha_Evento_2

FROM #Eventos_PCG AS A

INNER JOIN #Eventos_PCG AS B
    ON A.ID_Colaborador = B.ID_Colaborador
    AND A.ID_Evento_Candidato < B.ID_Evento_Candidato
    AND A.Fecha_Inicio <= B.Fecha_Fin
    AND A.Fecha_Fin >= B.Fecha_Inicio;

-- Validar superposiciones con absentismos existentes
-- Validar PCG contra absentismos registrados

SELECT
    E.ID_Evento_Candidato,
    E.ID_Colaborador,
    E.ID_Contrato,
    E.Fecha_Inicio AS Inicio_PCG,
    E.Fecha_Fin AS Fin_PCG,
    A.ID_Absentismo,
    A.ID_Tipo_Absentismo,
    A.Fecha_Inicio AS Inicio_Existente,
    A.Fecha_Fin AS Fin_Existente

FROM #Eventos_PCG AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Colaborador = C.ID_Colaborador

INNER JOIN dbo.Absentismos AS A
    ON C.ID_Contrato = A.ID_Contrato
    AND E.Fecha_Inicio <= A.Fecha_Fin
    AND E.Fecha_Fin >= A.Fecha_Inicio;

-- Inserción definitiva de PCG
-- Insertar permisos con goce de sueldo

INSERT INTO dbo.Absentismos (
    ID_Contrato,
    ID_Tipo_Absentismo,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles,
    Horas_Absentismo,
    Es_Planificado,
    Origen_Registro,
    ID_Solicitud_Vacaciones
)

SELECT
    E.ID_Contrato,
    5,
    E.Fecha_Inicio,
    E.Fecha_Fin,
    E.Dias_Habiles,
    E.Horas_Absentismo,
    1,
    N'Manual',
    NULL

FROM #Eventos_PCG AS E

WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Absentismos AS A

    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato

    WHERE C.ID_Colaborador = E.ID_Colaborador
        AND E.Fecha_Inicio <= A.Fecha_Fin
        AND E.Fecha_Fin >= A.Fecha_Inicio
);

SELECT @@ROWCOUNT AS Eventos_PCG_Insertados;

-- Validar registros insertados
-- Validar permisos con goce registrados

SELECT
    ID_Tipo_Absentismo,
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Corridos) AS Total_Dias_Corridos,
    SUM(Dias_Habiles) AS Total_Dias_Habiles,
    SUM(Horas_Absentismo) AS Total_Horas

FROM dbo.Absentismos

WHERE ID_Tipo_Absentismo = 5

GROUP BY ID_Tipo_Absentismo;

-- Actualizar jornadas disponibles
-- Retirar jornadas ocupadas por PCG

DELETE J
FROM #Jornadas_Disponibles_Absentismos AS J

WHERE EXISTS (
    SELECT 1
    FROM dbo.Absentismos AS A

    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato

    WHERE A.ID_Tipo_Absentismo = 5
        AND C.ID_Colaborador = J.ID_Colaborador
        AND J.Fecha BETWEEN A.Fecha_Inicio
                        AND A.Fecha_Fin
);

SELECT @@ROWCOUNT AS Jornadas_Retiradas;


-- Verificar disponibilidad restante

SELECT
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles

FROM #Jornadas_Disponibles_Absentismos;

-- Permisos sin goce de sueldo (PSG)
-- Proyección de eventos PSG
-- Permisos sin goce de sueldo

SELECT
    Anio,
    COUNT(*) AS Jornadas_Disponibles,
    COUNT(DISTINCT ID_Colaborador)
        AS Colaboradores_Disponibles,
    CAST(
        ROUND(COUNT(*) * 0.001, 0)
        AS INT
    ) AS Eventos_PSG_Objetivo

FROM #Jornadas_Disponibles_Absentismos

GROUP BY Anio
ORDER BY Anio;

-- Generación de candidatos PSG
-- Generar candidatos PSG
-- Permisos sin goce de sueldo

DROP TABLE IF EXISTS #Candidatos_PSG;

;WITH Base_PSG AS (
    SELECT
        J.*,
        ROW_NUMBER() OVER (
            PARTITION BY J.Anio
            ORDER BY NEWID()
        ) AS Orden_Aleatorio,
        COUNT(*) OVER (
            PARTITION BY J.Anio
        ) AS Total_Jornadas_Anio

    FROM #Jornadas_Disponibles_Absentismos AS J
)

SELECT
    ID_Turno,
    ID_Contrato,
    ID_Colaborador,
    ID_Historial,
    ID_Patron,
    Fecha AS Fecha_Inicio,
    Anio,
    Mes,
    Horas_Programadas,
    CAST(NULL AS INT) AS Valor_Aleatorio,
    CAST(NULL AS INT) AS Duracion_Objetivo

INTO #Candidatos_PSG

FROM Base_PSG

WHERE Orden_Aleatorio <=
    ROUND(Total_Jornadas_Anio * 0.001, 0);


-- Asignar valor aleatorio entre 0 y 99

UPDATE #Candidatos_PSG
SET Valor_Aleatorio =
    ABS(CHECKSUM(NEWID()) % 100);


-- Asignar duración objetivo

UPDATE #Candidatos_PSG
SET Duracion_Objetivo =
    CASE
        WHEN Valor_Aleatorio < 80 THEN 1
        WHEN Valor_Aleatorio < 95 THEN 2
        ELSE 3
    END;

-- Validar candidatos generados
-- Validar distribución anual

SELECT
    Anio,
    COUNT(*) AS Total_Candidatos
FROM #Candidatos_PSG
GROUP BY Anio
ORDER BY Anio;


-- Validar distribución de duración

SELECT
    Duracion_Objetivo,
    COUNT(*) AS Total_Eventos,
    SUM(Duracion_Objetivo) AS Jornadas_Objetivo
FROM #Candidatos_PSG
GROUP BY Duracion_Objetivo
ORDER BY Duracion_Objetivo;


-- Revisar muestra de candidatos

SELECT TOP (20) *
FROM #Candidatos_PSG
ORDER BY ID_Contrato, Fecha_Inicio;


-- Construcción de eventos efectivos PSG

DROP TABLE IF EXISTS #Eventos_PSG;

SELECT
    C.ID_Turno AS ID_Evento_Candidato,
    C.ID_Contrato,
    C.ID_Colaborador,
    C.Fecha_Inicio,
    MAX(J.Fecha) AS Fecha_Fin,
    C.Anio,
    COUNT(*) AS Dias_Habiles,
    SUM(J.Horas_Programadas) AS Horas_Absentismo

INTO #Eventos_PSG

FROM #Candidatos_PSG AS C

INNER JOIN #Jornadas_Disponibles_Absentismos AS J
    ON C.ID_Contrato = J.ID_Contrato
    AND C.ID_Colaborador = J.ID_Colaborador
    AND J.Fecha BETWEEN C.Fecha_Inicio
        AND DATEADD(
            DAY,
            C.Duracion_Objetivo - 1,
            C.Fecha_Inicio
        )

GROUP BY
    C.ID_Turno,
    C.ID_Contrato,
    C.ID_Colaborador,
    C.Fecha_Inicio,
    C.Anio,
    C.Duracion_Objetivo

HAVING COUNT(*) = C.Duracion_Objetivo
    AND COUNT(DISTINCT J.Fecha) = C.Duracion_Objetivo;

-- Validar eventos efectivos
-- Validar distribución de eventos PSG

SELECT
    Dias_Habiles,
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Habiles) AS Total_Jornadas,
    SUM(Horas_Absentismo) AS Total_Horas

FROM #Eventos_PSG

GROUP BY Dias_Habiles
ORDER BY Dias_Habiles;


-- Resumen general de eventos efectivos

SELECT
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Habiles) AS Total_Jornadas,
    SUM(Horas_Absentismo) AS Total_Horas,
    CAST(
        100.0 * SUM(Dias_Habiles) /
        NULLIF(
            (SELECT COUNT(*)
             FROM #Jornadas_Disponibles_Absentismos),
            0
        )
        AS DECIMAL(8,4)
    ) AS Tasa_PSG_Porcentual

FROM #Eventos_PSG;


-- Revisar muestra de eventos

SELECT TOP (20) *
FROM #Eventos_PSG
ORDER BY ID_Contrato, Fecha_Inicio;


-- Validaciones de integridad PSG
-- Validar superposiciones internas
-- Detectar superposiciones entre eventos PSG

SELECT
    A.ID_Colaborador,
    A.ID_Contrato,
    A.ID_Evento_Candidato AS Evento_1,
    A.Fecha_Inicio AS Inicio_Evento_1,
    A.Fecha_Fin AS Fin_Evento_1,
    B.ID_Evento_Candidato AS Evento_2,
    B.Fecha_Inicio AS Inicio_Evento_2,
    B.Fecha_Fin AS Fin_Evento_2

FROM #Eventos_PSG AS A

INNER JOIN #Eventos_PSG AS B
    ON A.ID_Colaborador = B.ID_Colaborador
    AND A.ID_Evento_Candidato < B.ID_Evento_Candidato
    AND A.Fecha_Inicio <= B.Fecha_Fin
    AND A.Fecha_Fin >= B.Fecha_Inicio

ORDER BY
    A.ID_Colaborador,
    A.Fecha_Inicio;

-- Validar duración y horas
-- Detectar inconsistencias en los eventos PSG

SELECT *
FROM #Eventos_PSG

WHERE Dias_Habiles IS NULL
    OR Dias_Habiles NOT BETWEEN 1 AND 3
    OR Fecha_Inicio IS NULL
    OR Fecha_Fin IS NULL
    OR Fecha_Fin < Fecha_Inicio
    OR Dias_Habiles <>
        DATEDIFF(DAY, Fecha_Inicio, Fecha_Fin) + 1
    OR Horas_Absentismo IS NULL
    OR Horas_Absentismo <= 0;

-- Validar vigencia contractual
-- Validar vigencia contractual de eventos PSG

SELECT
    E.*,
    C.Fecha_Ingreso,
    C.Fecha_Termino_Efectivo

FROM #Eventos_PSG AS E

LEFT JOIN dbo.Contratos AS C
    ON E.ID_Contrato = C.ID_Contrato

WHERE C.ID_Contrato IS NULL
    OR E.ID_Colaborador <> C.ID_Colaborador
    OR E.Fecha_Inicio < C.Fecha_Ingreso
    OR (
        C.Fecha_Termino_Efectivo IS NOT NULL
        AND E.Fecha_Fin > C.Fecha_Termino_Efectivo
    );

-- Validar superposiciones con absentismos existentes
-- Detectar cruces con absentismos registrados

SELECT
    E.ID_Evento_Candidato,
    E.ID_Colaborador,
    E.ID_Contrato,
    E.Fecha_Inicio AS Inicio_PSG,
    E.Fecha_Fin AS Fin_PSG,
    A.ID_Absentismo,
    A.ID_Tipo_Absentismo,
    A.Fecha_Inicio AS Inicio_Existente,
    A.Fecha_Fin AS Fin_Existente

FROM #Eventos_PSG AS E

INNER JOIN dbo.Contratos AS C
    ON E.ID_Colaborador = C.ID_Colaborador

INNER JOIN dbo.Absentismos AS A
    ON C.ID_Contrato = A.ID_Contrato
    AND E.Fecha_Inicio <= A.Fecha_Fin
    AND E.Fecha_Fin >= A.Fecha_Inicio;

-- Preparar inserción definitiva de PSG
-- Consultar estructura de la tabla definitiva

EXEC sp_help 'dbo.Absentismos';

-- Consultar catálogo de tipos de absentismo

SELECT *
FROM dbo.Tipos_Absentismo
ORDER BY ID_Tipo_Absentismo;

-- Inserción definitiva de PSG
-- Insertar permisos sin goce de sueldo

INSERT INTO dbo.Absentismos (
    ID_Contrato,
    ID_Tipo_Absentismo,
    Fecha_Inicio,
    Fecha_Fin,
    Dias_Habiles,
    Horas_Absentismo,
    Es_Planificado,
    Origen_Registro,
    ID_Solicitud_Vacaciones
)

SELECT
    E.ID_Contrato,
    6,
    E.Fecha_Inicio,
    E.Fecha_Fin,
    E.Dias_Habiles,
    E.Horas_Absentismo,
    1,
    N'Manual',
    NULL

FROM #Eventos_PSG AS E

WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Absentismos AS A

    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato

    WHERE C.ID_Colaborador = E.ID_Colaborador
        AND E.Fecha_Inicio <= A.Fecha_Fin
        AND E.Fecha_Fin >= A.Fecha_Inicio
);

SELECT @@ROWCOUNT AS Eventos_PSG_Insertados;

-- Validar permisos sin goce de sueldo registrados

SELECT
    ID_Tipo_Absentismo,
    COUNT(*) AS Total_Eventos,
    SUM(Dias_Corridos) AS Total_Dias_Corridos,
    SUM(Dias_Habiles) AS Total_Dias_Habiles,
    SUM(Horas_Absentismo) AS Total_Horas

FROM dbo.Absentismos

WHERE ID_Tipo_Absentismo = 6

GROUP BY ID_Tipo_Absentismo;

-- Actualizar jornadas disponibles
-- Retirar jornadas utilizadas por PSG

DELETE J
FROM #Jornadas_Disponibles_Absentismos AS J

WHERE EXISTS (
    SELECT 1
    FROM dbo.Absentismos AS A

    INNER JOIN dbo.Contratos AS C
        ON A.ID_Contrato = C.ID_Contrato

    WHERE A.ID_Tipo_Absentismo = 6
        AND C.ID_Colaborador = J.ID_Colaborador
        AND J.Fecha BETWEEN A.Fecha_Inicio
                        AND A.Fecha_Fin
);

SELECT @@ROWCOUNT AS Jornadas_Retiradas;


-- Verificar disponibilidad restante

SELECT
    COUNT(*) AS Jornadas_Disponibles,
    SUM(Horas_Programadas) AS Horas_Disponibles

FROM #Jornadas_Disponibles_Absentismos;