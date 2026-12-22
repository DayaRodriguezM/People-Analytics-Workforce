-- Revisar la estructura actual de la base de datos
USE PeopleAnalytics;
GO

SELECT
    s.name AS Esquema,
    t.name AS Tabla,
    c.column_id AS Orden,
    c.name AS Columna,
    ty.name AS Tipo_Dato,
    c.max_length AS Longitud,
    c.is_nullable AS Permite_NULL
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
INNER JOIN sys.columns AS c
    ON t.object_id = c.object_id
INNER JOIN sys.types AS ty
    ON c.user_type_id = ty.user_type_id
ORDER BY
    s.name,
    t.name,
    c.column_id;

-- Crear la tabla Tipos_Absentismo
USE PeopleAnalytics;
GO

CREATE TABLE dbo.Tipos_Absentismo (

    ID_Tipo_Absentismo INT IDENTITY(1,1) PRIMARY KEY,

    Codigo_Absentismo VARCHAR(10) NOT NULL UNIQUE,

    Nombre_Absentismo NVARCHAR(100) NOT NULL,

    Categoria_Absentismo NVARCHAR(50) NOT NULL,

    Base_Calculo NVARCHAR(30) NOT NULL,

    Descripcion NVARCHAR(250) NULL,

    Estado BIT NOT NULL DEFAULT 1,

    CONSTRAINT CK_Tipos_Absentismo_Base_Calculo
        CHECK (
            Base_Calculo IN (
                N'Días hábiles',
                N'Días corridos',
                N'Jornada programada',
                N'Según permiso'
            )
        )

);
GO

SELECT *
FROM dbo.Tipos_Absentismo;

-- Poblar catálogo de tipos de absentismo

INSERT INTO dbo.Tipos_Absentismo (
    Codigo_Absentismo,
    Nombre_Absentismo,
    Categoria_Absentismo,
    Base_Calculo,
    Descripcion
)
VALUES
(
    'VAC',
    N'Vacaciones',
    N'Descanso',
    N'Días hábiles',
    N'Feriado anual del colaborador'
),
(
    'LMC',
    N'Licencia médica común',
    N'Salud',
    N'Días corridos',
    N'Ausencia por enfermedad común'
),
(
    'LML',
    N'Licencia médica laboral',
    N'Salud laboral',
    N'Días corridos',
    N'Ausencia por accidente laboral o enfermedad profesional'
),
(
    'AI',
    N'Ausencia injustificada',
    N'Inasistencia',
    N'Jornada programada',
    N'Inasistencia sin justificación registrada'
),
(
    'PCG',
    N'Permiso con goce de sueldo',
    N'Permisos',
    N'Jornada programada',
    N'Permiso autorizado con remuneración'
),
(
    'PSG',
    N'Permiso sin goce de sueldo',
    N'Permisos',
    N'Jornada programada',
    N'Permiso autorizado sin remuneración'
),
(
    'PL',
    N'Permiso legal',
    N'Permisos legales',
    N'Según permiso',
    N'Permiso otorgado conforme a normativa aplicable'
),
(
    'PRE',
    N'Licencia prenatal',
    N'Maternidad',
    N'Días corridos',
    N'Periodo de descanso prenatal'
),
(
    'POST',
    N'Licencia postnatal',
    N'Maternidad',
    N'Días corridos',
    N'Periodo de descanso postnatal'
);

SELECT *
FROM dbo.Tipos_Absentismo
ORDER BY ID_Tipo_Absentismo;

-- Creación de la tabla de absentismos

USE PeopleAnalytics;
GO

CREATE TABLE dbo.Absentismos (

    ID_Absentismo INT IDENTITY(1,1) PRIMARY KEY,

    ID_Contrato INT NOT NULL,

    ID_Tipo_Absentismo INT NOT NULL,

    Fecha_Inicio DATE NOT NULL,

    Fecha_Fin DATE NOT NULL,

    Dias_Corridos AS (
        DATEDIFF(DAY, Fecha_Inicio, Fecha_Fin) + 1
    ) PERSISTED,

    Dias_Habiles INT NULL,

    Horas_Absentismo DECIMAL(10,2) NULL,

    Es_Planificado BIT NOT NULL,

    Origen_Registro NVARCHAR(50) NOT NULL,

    CONSTRAINT FK_Absentismos_Contratos
        FOREIGN KEY (ID_Contrato)
        REFERENCES dbo.Contratos(ID_Contrato),

    CONSTRAINT FK_Absentismos_Tipos
        FOREIGN KEY (ID_Tipo_Absentismo)
        REFERENCES dbo.Tipos_Absentismo(ID_Tipo_Absentismo),

    CONSTRAINT CK_Absentismos_Fechas
        CHECK (Fecha_Fin >= Fecha_Inicio),

    CONSTRAINT CK_Absentismos_Dias_Habiles
        CHECK (
            Dias_Habiles >= 0
            AND Dias_Habiles <= Dias_Corridos
        ),

    CONSTRAINT CK_Absentismos_Horas
        CHECK (Horas_Absentismo >= 0),

    CONSTRAINT CK_Absentismos_Origen
        CHECK (
            Origen_Registro IN (
                N'Automático',
                N'Manual',
                N'Licencia',
                N'Control de asistencia'
            )
        )
);
GO

-- Validar la creación
SELECT *
FROM dbo.Absentismos;

-- Creación de la tabla Calendario

USE PeopleAnalytics;
GO

CREATE TABLE dbo.Calendario (

    Fecha DATE PRIMARY KEY,

    Anio INT NOT NULL,

    Mes INT NOT NULL,

    Nombre_Mes NVARCHAR(20) NOT NULL,

    Trimestre INT NOT NULL,

    Dia_Mes INT NOT NULL,

    Dia_Semana INT NOT NULL,

    Nombre_Dia NVARCHAR(20) NOT NULL,

    Es_Fin_Semana BIT NOT NULL,

    Es_Feriado BIT NOT NULL DEFAULT 0,

    Nombre_Feriado NVARCHAR(150) NULL,

    Es_Dia_Habil AS (
        CONVERT(BIT,
            CASE
                WHEN Es_Fin_Semana = 0
                 AND Es_Feriado = 0
                THEN 1
                ELSE 0
            END
        )
    ) PERSISTED,

    CONSTRAINT CK_Calendario_Mes
        CHECK (Mes BETWEEN 1 AND 12),

    CONSTRAINT CK_Calendario_Trimestre
        CHECK (Trimestre BETWEEN 1 AND 4),

    CONSTRAINT CK_Calendario_Dia_Semana
        CHECK (Dia_Semana BETWEEN 1 AND 7)
);
GO

SELECT *
FROM dbo.Calendario;

-- Determinar el rango de fechas
-- Identificar el rango temporal de los contratos

SELECT
    MIN(Fecha_Ingreso) AS Primer_Ingreso,
    MAX(Fecha_Ingreso) AS Ultimo_Ingreso,
    MAX(Fecha_Termino_Efectivo) AS Ultima_Desvinculacion,
    MAX(Fecha_Vencimiento_Pactado) AS Ultimo_Vencimiento
FROM dbo.Contratos;

-- Identificar el rango temporal del historial laboral

SELECT
    MIN(Fecha_Desde) AS Primer_Movimiento,
    MAX(Fecha_Desde) AS Ultimo_Movimiento,
    MAX(Fecha_Hasta) AS Ultimo_Cierre
FROM dbo.Historial_Laboral;

-- Generar automáticamente las fechas
-- Poblar la tabla Calendario

USE PeopleAnalytics;
GO

SET LANGUAGE Spanish;
SET DATEFIRST 1;

DECLARE @Fecha_Inicial DATE = '20150101';
DECLARE @Fecha_Final DATE = '20271231';

;WITH Fechas AS (

    SELECT @Fecha_Inicial AS Fecha

    UNION ALL

    SELECT DATEADD(DAY, 1, Fecha)
    FROM Fechas
    WHERE Fecha < @Fecha_Final

)

INSERT INTO dbo.Calendario (
    Fecha,
    Anio,
    Mes,
    Nombre_Mes,
    Trimestre,
    Dia_Mes,
    Dia_Semana,
    Nombre_Dia,
    Es_Fin_Semana
)

SELECT
    Fecha,
    YEAR(Fecha),
    MONTH(Fecha),
    DATENAME(MONTH, Fecha),
    DATEPART(QUARTER, Fecha),
    DAY(Fecha),
    DATEPART(WEEKDAY, Fecha),
    DATENAME(WEEKDAY, Fecha),

    CASE
        WHEN DATEPART(WEEKDAY, Fecha) IN (6, 7)
        THEN 1
        ELSE 0
    END

FROM Fechas
OPTION (MAXRECURSION 0);

-- Validación: Cantidad y rango de fechas
SELECT
    COUNT(*) AS Total_Registros,
    MIN(Fecha) AS Fecha_Inicial,
    MAX(Fecha) AS Fecha_Final,
    DATEDIFF(DAY, MIN(Fecha), MAX(Fecha)) + 1
        AS Dias_Esperados
FROM dbo.Calendario;

-- Validación: distribución anual
SELECT
    Anio,
    COUNT(*) AS Total_Dias,
    SUM(CAST(Es_Fin_Semana AS INT)) AS Dias_Fin_Semana,
    SUM(CAST(Es_Dia_Habil AS INT)) AS Dias_Habiles
FROM dbo.Calendario
GROUP BY Anio
ORDER BY Anio;

-- Validación: revisar una semana específica
SELECT *
FROM dbo.Calendario
WHERE Fecha BETWEEN '20260914' AND '20260920'
ORDER BY Fecha;

-- Incorporar feriados nacionales de fecha fija

UPDATE dbo.Calendario
SET
    Es_Feriado = 1,
    Nombre_Feriado =
        CASE
            WHEN Mes = 1 AND Dia_Mes = 1
                THEN N'Año Nuevo'

            WHEN Mes = 5 AND Dia_Mes = 1
                THEN N'Día del Trabajo'

            WHEN Mes = 5 AND Dia_Mes = 21
                THEN N'Glorias Navales'

            WHEN Mes = 7 AND Dia_Mes = 16
                THEN N'Virgen del Carmen'

            WHEN Mes = 8 AND Dia_Mes = 15
                THEN N'Asunción de la Virgen'

            WHEN Mes = 9 AND Dia_Mes = 18
                THEN N'Independencia Nacional'

            WHEN Mes = 9 AND Dia_Mes = 19
                THEN N'Glorias del Ejército'

            WHEN Mes = 11 AND Dia_Mes = 1
                THEN N'Todos los Santos'

            WHEN Mes = 12 AND Dia_Mes = 8
                THEN N'Inmaculada Concepción'

            WHEN Mes = 12 AND Dia_Mes = 25
                THEN N'Navidad'
        END

WHERE
       (Mes = 1 AND Dia_Mes = 1)
    OR (Mes = 5 AND Dia_Mes IN (1, 21))
    OR (Mes = 7 AND Dia_Mes = 16)
    OR (Mes = 8 AND Dia_Mes = 15)
    OR (Mes = 9 AND Dia_Mes IN (18, 19))
    OR (Mes = 11 AND Dia_Mes = 1)
    OR (Mes = 12 AND Dia_Mes IN (8, 25));

-- Validar los feriados incorporados
SELECT
    Anio,
    COUNT(*) AS Total_Feriados
FROM dbo.Calendario
WHERE Es_Feriado = 1
GROUP BY Anio
ORDER BY Anio;

-- Comprobar nuestro ejemplo de vacaciones
SELECT
    Fecha,
    Nombre_Dia,
    Es_Fin_Semana,
    Es_Feriado,
    Nombre_Feriado,
    Es_Dia_Habil
FROM dbo.Calendario
WHERE Fecha BETWEEN '20260914' AND '20260920'
ORDER BY Fecha;

-- Incorporar feriados de Semana Santa

;WITH Viernes_Santo AS (

    SELECT CAST(Fecha AS DATE) AS Fecha
    FROM (VALUES
        ('20150403'),
        ('20160325'),
        ('20170414'),
        ('20180330'),
        ('20190419'),
        ('20200410'),
        ('20210402'),
        ('20220415'),
        ('20230407'),
        ('20240329'),
        ('20250418'),
        ('20260403'),
        ('20270326')
    ) AS V(Fecha)

),

Semana_Santa AS (

    SELECT
        Fecha,
        N'Viernes Santo' AS Nombre_Feriado
    FROM Viernes_Santo

    UNION ALL

    SELECT
        DATEADD(DAY, 1, Fecha),
        N'Sábado Santo'
    FROM Viernes_Santo

)

UPDATE C
SET
    C.Es_Feriado = 1,
    C.Nombre_Feriado = S.Nombre_Feriado

FROM dbo.Calendario AS C
INNER JOIN Semana_Santa AS S
    ON C.Fecha = S.Fecha;

-- Validar Semana Santa
SELECT
    Anio,
    Fecha,
    Nombre_Dia,
    Nombre_Feriado,
    Es_Feriado,
    Es_Dia_Habil
FROM dbo.Calendario
WHERE Nombre_Feriado IN (
    N'Viernes Santo',
    N'Sábado Santo'
)
ORDER BY Fecha;

-- Validar el total acumulado de feriados
SELECT
    Anio,
    COUNT(*) AS Total_Feriados
FROM dbo.Calendario
WHERE Es_Feriado = 1
GROUP BY Anio
ORDER BY Anio;

-- Incorporar feriados nacionales trasladables

;WITH Feriados_Base AS (

    SELECT
        Fecha,
        Dia_Semana,

        CASE
            WHEN Mes = 6 AND Dia_Mes = 29
                THEN N'San Pedro y San Pablo'

            WHEN Mes = 10 AND Dia_Mes = 12
                THEN N'Encuentro de Dos Mundos'

            WHEN Mes = 10 AND Dia_Mes = 31
                THEN N'Día de las Iglesias Evangélicas y Protestantes'
        END AS Nombre_Feriado,

        CASE
            WHEN Mes = 10 AND Dia_Mes = 31
                THEN 'EVANGELICO'
            ELSE 'TRASLADABLE'
        END AS Tipo_Feriado

    FROM dbo.Calendario

    WHERE (Mes = 6 AND Dia_Mes = 29)
       OR (Mes = 10 AND Dia_Mes IN (12, 31))

),

Feriados_Ajustados AS (

    SELECT
        Nombre_Feriado,

        CASE
            WHEN Tipo_Feriado = 'TRASLADABLE'
             AND Dia_Semana IN (2, 3, 4)
                THEN DATEADD(DAY, 1 - Dia_Semana, Fecha)

            WHEN Tipo_Feriado = 'TRASLADABLE'
             AND Dia_Semana = 5
                THEN DATEADD(DAY, 3, Fecha)

            WHEN Tipo_Feriado = 'EVANGELICO'
             AND Dia_Semana = 2
                THEN DATEADD(DAY, -4, Fecha)

            WHEN Tipo_Feriado = 'EVANGELICO'
             AND Dia_Semana = 3
                THEN DATEADD(DAY, 2, Fecha)

            ELSE Fecha

        END AS Fecha_Feriado

    FROM Feriados_Base

)

UPDATE C
SET
    C.Es_Feriado = 1,
    C.Nombre_Feriado = F.Nombre_Feriado

FROM dbo.Calendario AS C
INNER JOIN Feriados_Ajustados AS F
    ON C.Fecha = F.Fecha_Feriado;

-- Validar los feriados trasladables
SELECT
    Anio,
    Fecha,
    Nombre_Dia,
    Nombre_Feriado,
    Es_Feriado,
    Es_Dia_Habil
FROM dbo.Calendario
WHERE Nombre_Feriado IN (
    N'San Pedro y San Pablo',
    N'Encuentro de Dos Mundos',
    N'Día de las Iglesias Evangélicas y Protestantes'
)
ORDER BY Fecha;

SELECT
    Anio,
    COUNT(*) AS Total_Feriados
FROM dbo.Calendario
WHERE Es_Feriado = 1
GROUP BY Anio
ORDER BY Anio;

-- Incorporar el Día Nacional de los Pueblos Indígenas

UPDATE dbo.Calendario
SET
    Es_Feriado = 1,
    Nombre_Feriado = N'Día Nacional de los Pueblos Indígenas'
WHERE Fecha IN (
    '20210621',
    '20220621',
    '20230621',
    '20240620',
    '20250620',
    '20260621',
    '20270621'
);

-- Incorporar feriado adicional de Año Nuevo

UPDATE dbo.Calendario
SET
    Es_Feriado = 1,
    Nombre_Feriado = N'Feriado adicional de Año Nuevo'
WHERE Anio >= 2017
  AND Mes = 1
  AND Dia_Mes = 2
  AND Dia_Semana = 1;

-- Incorporar feriados adicionales de Fiestas Patrias

UPDATE dbo.Calendario
SET
    Es_Feriado = 1,
    Nombre_Feriado = N'Feriado adicional de Fiestas Patrias'
WHERE Mes = 9
  AND (
       (Dia_Mes = 17 AND Dia_Semana = 1)
    OR (Dia_Mes = 20 AND Dia_Semana = 5)
    OR (Dia_Mes = 17 AND Dia_Semana = 5
        AND Anio >= 2017)
  );

-- Feriado extraordinario de Fiestas Patrias 2022

UPDATE dbo.Calendario
SET
    Es_Feriado = 1,
    Nombre_Feriado = N'Feriado extraordinario de Fiestas Patrias'
WHERE Fecha = '20220916';

-- Validar los nuevos feriados
SELECT
    Anio,
    Fecha,
    Nombre_Dia,
    Nombre_Feriado,
    Es_Feriado,
    Es_Dia_Habil
FROM dbo.Calendario
WHERE Nombre_Feriado IN (
    N'Día Nacional de los Pueblos Indígenas',
    N'Feriado adicional de Año Nuevo',
    N'Feriado adicional de Fiestas Patrias',
    N'Feriado extraordinario de Fiestas Patrias'
)
ORDER BY Fecha;

SELECT
    Anio,
    COUNT(*) AS Total_Feriados
FROM dbo.Calendario
WHERE Es_Feriado = 1
GROUP BY Anio
ORDER BY Anio;

-- Incorporar feriado extraordinario del Censo 2017

UPDATE dbo.Calendario
SET
    Es_Feriado = 1,
    Nombre_Feriado = N'Censo Nacional de Población y Vivienda'
WHERE Fecha = '20170419';

-- Validar los feriados extraordinarios
SELECT
    Fecha,
    Nombre_Dia,
    Nombre_Feriado,
    Es_Feriado,
    Es_Dia_Habil
FROM dbo.Calendario
WHERE Fecha IN (
    '20170419',
    '20220916'
)
ORDER BY Fecha;

-- Incorporar feriados electorales nacionales

;WITH Feriados_Electorales AS (

    SELECT
        CAST(Fecha AS DATE) AS Fecha,
        Nombre_Feriado

    FROM (VALUES

        ('20161023', N'Elecciones municipales'),

        ('20170702', N'Elecciones primarias presidenciales'),
        ('20171119', N'Elecciones presidenciales y parlamentarias'),
        ('20171217', N'Segunda vuelta presidencial'),

        ('20201025', N'Plebiscito Nacional'),

        ('20210515', N'Elecciones municipales y constituyentes'),
        ('20210516', N'Elecciones municipales y constituyentes'),
        ('20210718', N'Elecciones primarias presidenciales'),
        ('20211121', N'Elecciones presidenciales y parlamentarias'),
        ('20211219', N'Segunda vuelta presidencial'),

        ('20220904', N'Plebiscito Constitucional'),

        ('20230507', N'Elecciones de consejeros constitucionales'),
        ('20231217', N'Plebiscito Constitucional'),

        ('20241027', N'Elecciones municipales y regionales'),

        ('20250629', N'Elecciones primarias presidenciales'),
        ('20251116', N'Elecciones presidenciales y parlamentarias'),
        ('20251214', N'Segunda vuelta presidencial')

    ) AS V(Fecha, Nombre_Feriado)

)

UPDATE C
SET
    C.Es_Feriado = 1,

    C.Nombre_Feriado =
        CASE

            WHEN C.Nombre_Feriado IS NULL
                THEN F.Nombre_Feriado

            WHEN CHARINDEX(
                F.Nombre_Feriado,
                C.Nombre_Feriado
            ) > 0
                THEN C.Nombre_Feriado

            ELSE CONCAT(
                C.Nombre_Feriado,
                N' / ',
                F.Nombre_Feriado
            )

        END

FROM dbo.Calendario AS C
INNER JOIN Feriados_Electorales AS F
    ON C.Fecha = F.Fecha;

-- Validar feriados electorales

SELECT
    Anio,
    Fecha,
    Nombre_Dia,
    Nombre_Feriado,
    Es_Feriado,
    Es_Dia_Habil
FROM dbo.Calendario
WHERE Nombre_Feriado LIKE N'%Elecciones%'
   OR Nombre_Feriado LIKE N'%Plebiscito%'
   OR Nombre_Feriado LIKE N'%Segunda vuelta%'
ORDER BY Fecha;

-- Validar coincidencia de feriados

SELECT
    Fecha,
    Nombre_Feriado,
    Es_Feriado,
    Es_Dia_Habil
FROM dbo.Calendario
WHERE Fecha = '20250629';

-- Crear tabla de feriados regionales

USE PeopleAnalytics;
GO

CREATE TABLE dbo.Feriados_Regionales (

    ID_Feriado_Regional INT IDENTITY(1,1) PRIMARY KEY,

    ID_Region INT NOT NULL,

    Fecha DATE NOT NULL,

    Nombre_Feriado NVARCHAR(150) NOT NULL,

    Referencia_Legal NVARCHAR(50) NULL,

    CONSTRAINT FK_Feriados_Regionales_Region
        FOREIGN KEY (ID_Region)
        REFERENCES dbo.Regiones(ID_Region),

    CONSTRAINT FK_Feriados_Regionales_Calendario
        FOREIGN KEY (Fecha)
        REFERENCES dbo.Calendario(Fecha),

    CONSTRAINT UQ_Feriados_Regionales
        UNIQUE (ID_Region, Fecha)

);
GO

SELECT *
FROM dbo.Feriados_Regionales;

-- Identificadores de nuestras regiones
SELECT
    ID_Region,
    Nombre_Region,
    Zona_Geografica
FROM dbo.Regiones
ORDER BY ID_Region;

-- Validar ciudades donde tenemos presencia:
SELECT DISTINCT
    R.ID_Region,
    R.Nombre_Region,
    I.Ciudad
FROM dbo.Instalaciones AS I
INNER JOIN dbo.Regiones AS R
    ON I.ID_Region = R.ID_Region
ORDER BY
    R.ID_Region,
    I.Ciudad;

-- Identificar regiones con presencia operativa

SELECT
    R.ID_Region,
    R.Nombre_Region,
    COUNT(I.ID_Instalacion) AS Total_Instalaciones,
    MIN(I.Fecha_Apertura) AS Primera_Apertura
FROM dbo.Regiones AS R
INNER JOIN dbo.Instalaciones AS I
    ON R.ID_Region = I.ID_Region
GROUP BY
    R.ID_Region,
    R.Nombre_Region
ORDER BY
    R.ID_Region;

-- Incorporar segunda vuelta de gobernadores regionales 2021

UPDATE dbo.Calendario
SET
    Es_Feriado = 1,
    Nombre_Feriado =
        N'Segunda vuelta de gobernadores regionales'
WHERE Fecha = '20210613';


-- Validación general del calendario
SELECT
    Anio,
    COUNT(*) AS Total_Dias,

    SUM(CAST(Es_Feriado AS INT))
        AS Total_Feriados,

    SUM(CAST(Es_Fin_Semana AS INT))
        AS Dias_Fin_Semana,

    SUM(CAST(Es_Dia_Habil AS INT))
        AS Dias_Habiles,

    SUM(
        CASE
            WHEN Es_Feriado = 1
             AND Es_Fin_Semana = 0
            THEN 1
            ELSE 0
        END
    ) AS Feriados_Entre_Semana

FROM dbo.Calendario
GROUP BY Anio
ORDER BY Anio;

-- Revisar las jornadas existentes

SELECT *
FROM dbo.Jornadas
ORDER BY ID_Jornada;

-- Revisar los cargos y niveles organizacionales

SELECT *
FROM dbo.Cargos
ORDER BY ID_Cargo;

-- Distribución histórica de cargos y jornadas

SELECT
    C.Nivel_Cargo,
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales,

    COUNT(*) AS Total_Registros_Historicos,

    COUNT(DISTINCT H.ID_Contrato)
        AS Total_Contratos

FROM dbo.Historial_Laboral AS H

INNER JOIN dbo.Cargos AS C
    ON H.ID_Cargo = C.ID_Cargo

INNER JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada

GROUP BY
    C.Nivel_Cargo,
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales

ORDER BY
    C.Nivel_Cargo,
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales DESC;

-- Crear la tabla Patrones_Turnos
-- Creación de la tabla Patrones_Turnos

USE PeopleAnalytics;
GO

CREATE TABLE dbo.Patrones_Turnos (

    ID_Patron INT IDENTITY(1,1) PRIMARY KEY,

    ID_Jornada INT NOT NULL,

    Codigo_Patron VARCHAR(30) NOT NULL UNIQUE,

    Nombre_Patron NVARCHAR(100) NOT NULL,

    Horas_Lunes DECIMAL(4,2) NOT NULL DEFAULT 0,

    Horas_Martes DECIMAL(4,2) NOT NULL DEFAULT 0,

    Horas_Miercoles DECIMAL(4,2) NOT NULL DEFAULT 0,

    Horas_Jueves DECIMAL(4,2) NOT NULL DEFAULT 0,

    Horas_Viernes DECIMAL(4,2) NOT NULL DEFAULT 0,

    Horas_Sabado DECIMAL(4,2) NOT NULL DEFAULT 0,

    Horas_Domingo DECIMAL(4,2) NOT NULL DEFAULT 0,

    Total_Horas AS (
          Horas_Lunes
        + Horas_Martes
        + Horas_Miercoles
        + Horas_Jueves
        + Horas_Viernes
        + Horas_Sabado
        + Horas_Domingo
    ) PERSISTED,

    Dias_Trabajo AS (
          CASE WHEN Horas_Lunes > 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Martes > 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Miercoles > 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Jueves > 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Viernes > 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Sabado > 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Domingo > 0 THEN 1 ELSE 0 END
    ) PERSISTED,

    Dias_Descanso AS (
          CASE WHEN Horas_Lunes = 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Martes = 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Miercoles = 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Jueves = 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Viernes = 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Sabado = 0 THEN 1 ELSE 0 END
        + CASE WHEN Horas_Domingo = 0 THEN 1 ELSE 0 END
    ) PERSISTED,

    Estado BIT NOT NULL DEFAULT 1,

    CONSTRAINT FK_Patrones_Turnos_Jornadas
        FOREIGN KEY (ID_Jornada)
        REFERENCES dbo.Jornadas(ID_Jornada),

    CONSTRAINT CK_Patrones_Turnos_Horas_Diarias
        CHECK (
            Horas_Lunes BETWEEN 0 AND 10
            AND Horas_Martes BETWEEN 0 AND 10
            AND Horas_Miercoles BETWEEN 0 AND 10
            AND Horas_Jueves BETWEEN 0 AND 10
            AND Horas_Viernes BETWEEN 0 AND 10
            AND Horas_Sabado BETWEEN 0 AND 10
            AND Horas_Domingo BETWEEN 0 AND 10
        ),

    CONSTRAINT CK_Patrones_Turnos_Total_Horas
        CHECK (Total_Horas IN (20, 30, 40, 42, 44, 45)),

    CONSTRAINT CK_Patrones_Turnos_Dias_Trabajo
        CHECK (Dias_Trabajo BETWEEN 2 AND 5)

);
GO

-- Validar la creación de la tabla
SELECT *
FROM dbo.Patrones_Turnos;

-- Generar patrones de jornadas administrativas

INSERT INTO dbo.Patrones_Turnos (
    ID_Jornada,
    Codigo_Patron,
    Nombre_Patron,
    Horas_Lunes,
    Horas_Martes,
    Horas_Miercoles,
    Horas_Jueves,
    Horas_Viernes,
    Horas_Sabado,
    Horas_Domingo
)

SELECT
    J.ID_Jornada,

    CONCAT('ADM_', J.Codigo_PHT, '_',
        CAST(J.Horas_Semanales AS INT)),

    CONCAT(N'Administrativa ',
        J.Codigo_PHT, N' - ',
        CAST(J.Horas_Semanales AS INT), N' horas'),

    P.Horas_LJ,
    P.Horas_LJ,
    P.Horas_LJ,
    P.Horas_LJ,
    P.Horas_Viernes,
    0,
    0

FROM dbo.Jornadas AS J

INNER JOIN (
    VALUES
        (45, 9.00, 9.00),
        (44, 9.00, 8.00),
        (42, 8.50, 8.00),
        (40, 8.00, 8.00),
        (30, 6.00, 6.00),
        (20, 4.00, 4.00)
) AS P(Horas_Semanales, Horas_LJ, Horas_Viernes)

    ON J.Horas_Semanales = P.Horas_Semanales

WHERE J.Tipo_Jornada = N'Administrativa'

AND NOT EXISTS (
    SELECT 1
    FROM dbo.Patrones_Turnos AS PT
    WHERE PT.Codigo_Patron =
        CONCAT('ADM_', J.Codigo_PHT, '_',
            CAST(J.Horas_Semanales AS INT))
);

-- Generar patrones FT rotativos 5x2

;WITH Descansos AS (

    SELECT Dia_Descanso
    FROM (VALUES
        (1), (2), (3), (4),
        (5), (6), (7)
    ) AS V(Dia_Descanso)

),

Dias AS (

    SELECT Dia_Semana
    FROM (VALUES
        (1), (2), (3), (4),
        (5), (6), (7)
    ) AS V(Dia_Semana)

),

Distribucion AS (

    SELECT
        J.ID_Jornada,
        J.Horas_Semanales,
        D.Dia_Descanso,
        S.Dia_Semana,

        CASE
            WHEN S.Dia_Semana = D.Dia_Descanso
              OR S.Dia_Semana = D.Dia_Descanso % 7 + 1
            THEN 0

            ELSE J.Horas_Semanales / 5.0

        END AS Horas_Dia

    FROM dbo.Jornadas AS J
    CROSS JOIN Descansos AS D
    CROSS JOIN Dias AS S

    WHERE J.Codigo_PHT = 'FT'
      AND J.Tipo_Jornada = N'Rotativa'

)

INSERT INTO dbo.Patrones_Turnos (
    ID_Jornada,
    Codigo_Patron,
    Nombre_Patron,
    Horas_Lunes,
    Horas_Martes,
    Horas_Miercoles,
    Horas_Jueves,
    Horas_Viernes,
    Horas_Sabado,
    Horas_Domingo
)

SELECT
    ID_Jornada,

    CONCAT(
        'ROT_FT_', ID_Jornada,
        '_P', Dia_Descanso
    ),

    CONCAT(
        N'FT Rotativa ',
        CAST(Horas_Semanales AS INT),
        N' horas - Patrón ',
        Dia_Descanso
    ),

    MAX(CASE WHEN Dia_Semana = 1 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 2 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 3 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 4 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 5 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 6 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 7 THEN Horas_Dia END)

FROM Distribucion AS D

WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Patrones_Turnos AS P
    WHERE P.Codigo_Patron = CONCAT(
        'ROT_FT_', D.ID_Jornada,
        '_P', D.Dia_Descanso
    )
)

GROUP BY
    ID_Jornada,
    Horas_Semanales,
    Dia_Descanso;

-- Revisar los patrones FT rotativos

SELECT
    P.*
FROM dbo.Patrones_Turnos AS P
INNER JOIN dbo.Jornadas AS J
    ON P.ID_Jornada = J.ID_Jornada
WHERE J.Codigo_PHT = 'FT'
  AND J.Tipo_Jornada = N'Rotativa'
ORDER BY
    P.ID_Jornada,
    P.Codigo_Patron;

-- Validar las reglas de negocio
-- Detectar patrones FT rotativos incorrectos

SELECT
    P.ID_Patron,
    P.Codigo_Patron,
    J.Horas_Semanales,
    P.Total_Horas,
    P.Dias_Trabajo,
    P.Dias_Descanso

FROM dbo.Patrones_Turnos AS P

INNER JOIN dbo.Jornadas AS J
    ON P.ID_Jornada = J.ID_Jornada

WHERE J.Codigo_PHT = 'FT'
  AND J.Tipo_Jornada = N'Rotativa'
  AND (
       P.Total_Horas <> J.Horas_Semanales
    OR P.Dias_Trabajo <> 5
    OR P.Dias_Descanso <> 2
  );

-- Generar patrones PT30 rotativos de 4 y 5 días

;WITH Descansos AS (

    SELECT Dia_Descanso
    FROM (VALUES
        (1), (2), (3), (4),
        (5), (6), (7)
    ) AS V(Dia_Descanso)

),

Dias AS (

    SELECT Dia_Semana
    FROM (VALUES
        (1), (2), (3), (4),
        (5), (6), (7)
    ) AS V(Dia_Semana)

),

Modalidades AS (

    SELECT Dias_Trabajo, Dias_Descanso
    FROM (VALUES
        (5, 2),
        (4, 3)
    ) AS V(Dias_Trabajo, Dias_Descanso)

),

Distribucion AS (

    SELECT
        J.ID_Jornada,
        M.Dias_Trabajo,
        M.Dias_Descanso,
        D.Dia_Descanso,
        S.Dia_Semana,

        CASE
            WHEN
                (S.Dia_Semana - D.Dia_Descanso + 7) % 7
                < M.Dias_Descanso
            THEN 0

            ELSE J.Horas_Semanales / M.Dias_Trabajo

        END AS Horas_Dia

    FROM dbo.Jornadas AS J

    CROSS JOIN Descansos AS D
    CROSS JOIN Dias AS S
    CROSS JOIN Modalidades AS M

    WHERE J.Codigo_PHT = 'PT30'
      AND J.Tipo_Jornada = N'Rotativa'

)

INSERT INTO dbo.Patrones_Turnos (
    ID_Jornada,
    Codigo_Patron,
    Nombre_Patron,
    Horas_Lunes,
    Horas_Martes,
    Horas_Miercoles,
    Horas_Jueves,
    Horas_Viernes,
    Horas_Sabado,
    Horas_Domingo
)

SELECT
    ID_Jornada,

    CONCAT(
        'ROT_PT30_', ID_Jornada,
        '_', Dias_Trabajo, 'D_P', Dia_Descanso
    ),

    CONCAT(
        N'PT30 Rotativa - ',
        Dias_Trabajo, N' días - Patrón ',
        Dia_Descanso
    ),

    MAX(CASE WHEN Dia_Semana = 1 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 2 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 3 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 4 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 5 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 6 THEN Horas_Dia END),
    MAX(CASE WHEN Dia_Semana = 7 THEN Horas_Dia END)

FROM Distribucion AS D

WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Patrones_Turnos AS P
    WHERE P.Codigo_Patron = CONCAT(
        'ROT_PT30_', D.ID_Jornada,
        '_', D.Dias_Trabajo, 'D_P',
        D.Dia_Descanso
    )
)

GROUP BY
    ID_Jornada,
    Dias_Trabajo,
    Dia_Descanso;


-- Generar patrón PT20 rotativo de fin de semana

INSERT INTO dbo.Patrones_Turnos (
    ID_Jornada,
    Codigo_Patron,
    Nombre_Patron,
    Horas_Lunes,
    Horas_Martes,
    Horas_Miercoles,
    Horas_Jueves,
    Horas_Viernes,
    Horas_Sabado,
    Horas_Domingo
)

SELECT
    J.ID_Jornada,

    CONCAT('ROT_PT20_', J.ID_Jornada, '_FDS'),

    N'PT20 Rotativa - Fin de semana',

    0, 0, 0, 0, 0, 10, 10

FROM dbo.Jornadas AS J

WHERE J.Codigo_PHT = 'PT20'
  AND J.Tipo_Jornada = N'Rotativa'

  AND NOT EXISTS (
      SELECT 1
      FROM dbo.Patrones_Turnos AS P
      WHERE P.Codigo_Patron =
          CONCAT('ROT_PT20_', J.ID_Jornada, '_FDS')
  );

-- Validar el catálogo completo
-- Resumen general de patrones de turnos

SELECT
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales,
    P.Dias_Trabajo,
    P.Dias_Descanso,
    COUNT(*) AS Total_Patrones

FROM dbo.Patrones_Turnos AS P

INNER JOIN dbo.Jornadas AS J
    ON P.ID_Jornada = J.ID_Jornada

GROUP BY
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales,
    P.Dias_Trabajo,
    P.Dias_Descanso

ORDER BY
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales DESC,
    P.Dias_Trabajo DESC;

-- Validación integral de reglas de negocio
-- Detectar patrones que incumplen las reglas acordadas

SELECT
    P.ID_Patron,
    P.Codigo_Patron,
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales,
    P.Total_Horas,
    P.Dias_Trabajo,
    P.Dias_Descanso

FROM dbo.Patrones_Turnos AS P

INNER JOIN dbo.Jornadas AS J
    ON P.ID_Jornada = J.ID_Jornada

WHERE

    P.Total_Horas <> J.Horas_Semanales

    OR (
        J.Codigo_PHT = 'FT'
        AND P.Dias_Trabajo <> 5
    )

    OR (
        J.Tipo_Jornada = N'Administrativa'
        AND (
               P.Horas_Sabado <> 0
            OR P.Horas_Domingo <> 0
            OR P.Dias_Trabajo <> 5
        )
    )

    OR (
        J.Codigo_PHT = 'PT30'
        AND J.Tipo_Jornada = N'Rotativa'
        AND P.Dias_Trabajo NOT IN (4, 5)
    )

    OR (
        J.Codigo_PHT = 'PT20'
        AND J.Tipo_Jornada = N'Rotativa'
        AND (
               P.Dias_Trabajo <> 2
            OR P.Horas_Sabado <> 10
            OR P.Horas_Domingo <> 10
        )
    );

-- Validación final de patrones
SELECT COUNT(*) AS Total_Patrones
FROM dbo.Patrones_Turnos;

-- Crear tabla de turnos programados

USE PeopleAnalytics;
GO

CREATE TABLE dbo.Turnos_Programados (

    ID_Turno BIGINT IDENTITY(1,1) PRIMARY KEY,

    ID_Contrato INT NOT NULL,

    ID_Historial INT NOT NULL,

    ID_Patron INT NOT NULL,

    Fecha DATE NOT NULL,

    Horas_Programadas DECIMAL(4,2) NOT NULL,

    Es_Descanso BIT NOT NULL,

    Es_Feriado_No_Trabajado BIT NOT NULL DEFAULT 0,

    CONSTRAINT FK_Turnos_Contratos
        FOREIGN KEY (ID_Contrato)
        REFERENCES dbo.Contratos(ID_Contrato),

    CONSTRAINT FK_Turnos_Historial
        FOREIGN KEY (ID_Historial)
        REFERENCES dbo.Historial_Laboral(ID_Historial),

    CONSTRAINT FK_Turnos_Patrones
        FOREIGN KEY (ID_Patron)
        REFERENCES dbo.Patrones_Turnos(ID_Patron),

    CONSTRAINT FK_Turnos_Calendario
        FOREIGN KEY (Fecha)
        REFERENCES dbo.Calendario(Fecha),

    CONSTRAINT UQ_Turnos_Contrato_Fecha
        UNIQUE (ID_Contrato, Fecha),

    CONSTRAINT CK_Turnos_Horas
        CHECK (Horas_Programadas BETWEEN 0 AND 10),

    CONSTRAINT CK_Turnos_Descanso
        CHECK (
            (
                Es_Descanso = 1
                AND Horas_Programadas = 0
                AND Es_Feriado_No_Trabajado = 0
            )
            OR
            (
                Es_Descanso = 0
                AND Es_Feriado_No_Trabajado = 1
                AND Horas_Programadas = 0
            )
            OR
            (
                Es_Descanso = 0
                AND Es_Feriado_No_Trabajado = 0
                AND Horas_Programadas > 0
            )
        )

);
GO

SELECT *
FROM dbo.Turnos_Programados;

-- Confirmar la creación de Turnos_Programados
SELECT *
FROM dbo.Turnos_Programados;

-- Estimar la cantidad de registros diarios por contrato

DECLARE @Fecha_Corte DATE = '20261231';

SELECT
    COUNT(*) AS Total_Contratos,

    SUM(
        CAST(
            DATEDIFF(
                DAY,
                Fecha_Ingreso,
                CASE
                    WHEN Fecha_Termino_Efectivo IS NULL
                      OR Fecha_Termino_Efectivo > @Fecha_Corte
                    THEN @Fecha_Corte
                    ELSE Fecha_Termino_Efectivo
                END
            ) + 1 AS BIGINT
        )
    ) AS Total_Turnos_Estimados

FROM dbo.Contratos

WHERE Fecha_Ingreso <= @Fecha_Corte;

-- Validar cobertura diaria del historial laboral

DECLARE @Fecha_Corte DATE = '20261231';

SELECT
    C.ID_Contrato,
    CA.Fecha,
    COUNT(H.ID_Historial) AS Total_Historiales

FROM dbo.Contratos AS C

INNER JOIN dbo.Calendario AS CA
    ON CA.Fecha >= C.Fecha_Ingreso
    AND CA.Fecha <= COALESCE(
        C.Fecha_Termino_Efectivo,
        @Fecha_Corte
    )
    AND CA.Fecha <= @Fecha_Corte

LEFT JOIN dbo.Historial_Laboral AS H
    ON C.ID_Contrato = H.ID_Contrato
    AND CA.Fecha >= H.Fecha_Desde
    AND CA.Fecha <= COALESCE(
        H.Fecha_Hasta,
        @Fecha_Corte
    )

GROUP BY
    C.ID_Contrato,
    CA.Fecha

HAVING COUNT(H.ID_Historial) <> 1;

-- Detectar jornadas sin patrones disponibles

SELECT DISTINCT
    J.ID_Jornada,
    J.Codigo_PHT,
    J.Tipo_Jornada,
    J.Horas_Semanales

FROM dbo.Historial_Laboral AS H

INNER JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada

WHERE NOT EXISTS (

    SELECT 1
    FROM dbo.Patrones_Turnos AS P
    WHERE P.ID_Jornada = J.ID_Jornada
      AND P.Estado = 1

);

-- Revisar los patrones disponibles para domingos libres
-- Clasificar patrones según descanso dominical

SELECT
    J.ID_Jornada,
    J.Codigo_PHT,
    J.Horas_Semanales,
    P.Dias_Trabajo,

    COUNT(*) AS Total_Patrones,

    SUM(
        CASE
            WHEN P.Horas_Domingo = 0 THEN 1
            ELSE 0
        END
    ) AS Patrones_Domingo_Libre,

    SUM(
        CASE
            WHEN P.Horas_Domingo > 0 THEN 1
            ELSE 0
        END
    ) AS Patrones_Domingo_Trabajado

FROM dbo.Patrones_Turnos AS P

INNER JOIN dbo.Jornadas AS J
    ON P.ID_Jornada = J.ID_Jornada

WHERE J.Tipo_Jornada = N'Rotativa'
  AND P.Estado = 1

GROUP BY
    J.ID_Jornada,
    J.Codigo_PHT,
    J.Horas_Semanales,
    P.Dias_Trabajo

ORDER BY
    J.ID_Jornada,
    P.Dias_Trabajo DESC;


-- Identificar transiciones compatibles entre patrones

;WITH Continuidad AS (

    SELECT
        P.ID_Patron,
        P.ID_Jornada,
        P.Codigo_Patron,
        P.Dias_Trabajo,
        P.Horas_Domingo,

        CASE
            WHEN P.Horas_Domingo = 0 THEN 0
            WHEN P.Horas_Sabado = 0 THEN 1
            WHEN P.Horas_Viernes = 0 THEN 2
            WHEN P.Horas_Jueves = 0 THEN 3
            WHEN P.Horas_Miercoles = 0 THEN 4
            WHEN P.Horas_Martes = 0 THEN 5
            ELSE 6
        END AS Dias_Trabajo_Final,

        CASE
            WHEN P.Horas_Lunes = 0 THEN 0
            WHEN P.Horas_Martes = 0 THEN 1
            WHEN P.Horas_Miercoles = 0 THEN 2
            WHEN P.Horas_Jueves = 0 THEN 3
            WHEN P.Horas_Viernes = 0 THEN 4
            WHEN P.Horas_Sabado = 0 THEN 5
            ELSE 6
        END AS Dias_Trabajo_Inicio

    FROM dbo.Patrones_Turnos AS P

    INNER JOIN dbo.Jornadas AS J
        ON P.ID_Jornada = J.ID_Jornada

    WHERE J.Tipo_Jornada = N'Rotativa'
      AND J.Codigo_PHT IN ('FT', 'PT30')
      AND P.Estado = 1

)

SELECT
    A.ID_Jornada,
    A.Codigo_Patron AS Patron_Semana_1,
    B.Codigo_Patron AS Patron_Semana_2,

    A.Dias_Trabajo_Final,
    B.Dias_Trabajo_Inicio,

    A.Dias_Trabajo_Final
        + B.Dias_Trabajo_Inicio
        AS Dias_Consecutivos,

    A.Horas_Domingo AS Domingo_Semana_1,
    B.Horas_Domingo AS Domingo_Semana_2

FROM Continuidad AS A

INNER JOIN Continuidad AS B
    ON A.ID_Jornada = B.ID_Jornada
    AND A.Dias_Trabajo = B.Dias_Trabajo

WHERE A.Dias_Trabajo_Final
    + B.Dias_Trabajo_Inicio <= 6

AND (
       (A.Horas_Domingo = 0 AND B.Horas_Domingo > 0)
    OR (A.Horas_Domingo > 0 AND B.Horas_Domingo = 0)
)

ORDER BY
    A.ID_Jornada,
    A.Codigo_Patron,
    B.Codigo_Patron;

-- Crear la vista vw_Ciclos_Rotativos
-- Identificar ciclos rotativos compatibles
-- en ambas direcciones

GO

CREATE OR ALTER VIEW dbo.vw_Ciclos_Rotativos
AS

WITH Continuidad AS (

    SELECT
        P.ID_Patron,
        P.ID_Jornada,
        P.Codigo_Patron,
        P.Dias_Trabajo,
        P.Horas_Domingo,

        CASE
            WHEN P.Horas_Domingo = 0 THEN 0
            WHEN P.Horas_Sabado = 0 THEN 1
            WHEN P.Horas_Viernes = 0 THEN 2
            WHEN P.Horas_Jueves = 0 THEN 3
            WHEN P.Horas_Miercoles = 0 THEN 4
            WHEN P.Horas_Martes = 0 THEN 5
            ELSE 6
        END AS Dias_Trabajo_Final,

        CASE
            WHEN P.Horas_Lunes = 0 THEN 0
            WHEN P.Horas_Martes = 0 THEN 1
            WHEN P.Horas_Miercoles = 0 THEN 2
            WHEN P.Horas_Jueves = 0 THEN 3
            WHEN P.Horas_Viernes = 0 THEN 4
            WHEN P.Horas_Sabado = 0 THEN 5
            ELSE 6
        END AS Dias_Trabajo_Inicio

    FROM dbo.Patrones_Turnos AS P

    INNER JOIN dbo.Jornadas AS J
        ON P.ID_Jornada = J.ID_Jornada

    WHERE J.Tipo_Jornada = N'Rotativa'
      AND J.Codigo_PHT IN ('FT', 'PT30')
      AND P.Estado = 1

)

SELECT
    A.ID_Jornada,

    A.Dias_Trabajo,

    A.ID_Patron AS ID_Patron_Domingo_Libre,

    B.ID_Patron AS ID_Patron_Domingo_Trabajado,

    A.Codigo_Patron AS Patron_Domingo_Libre,

    B.Codigo_Patron AS Patron_Domingo_Trabajado,

    A.Dias_Trabajo_Final
        + B.Dias_Trabajo_Inicio
        AS Continuidad_AB,

    B.Dias_Trabajo_Final
        + A.Dias_Trabajo_Inicio
        AS Continuidad_BA

FROM Continuidad AS A

INNER JOIN Continuidad AS B
    ON A.ID_Jornada = B.ID_Jornada
    AND A.Dias_Trabajo = B.Dias_Trabajo

WHERE A.Horas_Domingo = 0

  AND B.Horas_Domingo > 0

  AND A.Dias_Trabajo_Final
      + B.Dias_Trabajo_Inicio <= 6

  AND B.Dias_Trabajo_Final
      + A.Dias_Trabajo_Inicio <= 6;

GO

-- Validar nuestra nueva vista
SELECT *
FROM dbo.vw_Ciclos_Rotativos
ORDER BY
    ID_Jornada,
    Dias_Trabajo,
    ID_Patron_Domingo_Libre;

-- Validar cantidad de ciclos disponibles para cada jornada.
SELECT
    J.Codigo_PHT,
    J.Horas_Semanales,
    C.Dias_Trabajo,
    COUNT(*) AS Total_Ciclos

FROM dbo.vw_Ciclos_Rotativos AS C

INNER JOIN dbo.Jornadas AS J
    ON C.ID_Jornada = J.ID_Jornada

GROUP BY
    J.Codigo_PHT,
    J.Horas_Semanales,
    C.Dias_Trabajo

ORDER BY
    J.Codigo_PHT,
    J.Horas_Semanales DESC,
    C.Dias_Trabajo DESC;

-- Numerar los ciclos rotativos disponibles

GO

CREATE OR ALTER VIEW dbo.vw_Ciclos_Rotativos_Numerados
AS

SELECT
    C.*,

    ROW_NUMBER() OVER (
        PARTITION BY
            C.ID_Jornada,
            C.Dias_Trabajo

        ORDER BY
            C.ID_Patron_Domingo_Libre,
            C.ID_Patron_Domingo_Trabajado

    ) AS Numero_Ciclo,

    COUNT(*) OVER (
        PARTITION BY
            C.ID_Jornada,
            C.Dias_Trabajo

    ) AS Total_Ciclos

FROM dbo.vw_Ciclos_Rotativos AS C;

GO

-- Validar la nueva vista
SELECT *
FROM dbo.vw_Ciclos_Rotativos_Numerados
ORDER BY
    ID_Jornada,
    Dias_Trabajo DESC,
    Numero_Ciclo;

-- Asignar ciclos rotativos al historial laboral

GO

CREATE OR ALTER VIEW dbo.vw_Asignacion_Ciclos
AS

WITH Base AS (

    SELECT
        H.ID_Historial,
        H.ID_Contrato,
        H.ID_Jornada,
        H.ID_Cargo,
        H.ID_Instalacion,
        H.Fecha_Desde,
        H.Fecha_Hasta,

        J.Codigo_PHT,
        J.Tipo_Jornada,
        J.Horas_Semanales,

        CASE
            WHEN J.Codigo_PHT = 'FT'
                THEN 5

            WHEN J.Codigo_PHT = 'PT30'
                THEN CASE
                    WHEN H.ID_Contrato % 2 = 0 THEN 4
                    ELSE 5
                END

        END AS Dias_Trabajo,

        (H.ID_Contrato / 2) % 2
            AS Grupo_Rotacion

    FROM dbo.Historial_Laboral AS H

    INNER JOIN dbo.Jornadas AS J
        ON H.ID_Jornada = J.ID_Jornada

    WHERE J.Tipo_Jornada = N'Rotativa'
      AND J.Codigo_PHT IN ('FT', 'PT30')

)

SELECT
    B.*,

    C.Numero_Ciclo,

    C.ID_Patron_Domingo_Libre,
    C.ID_Patron_Domingo_Trabajado,

    C.Patron_Domingo_Libre,
    C.Patron_Domingo_Trabajado

FROM Base AS B

INNER JOIN dbo.vw_Ciclos_Rotativos_Numerados AS C
    ON B.ID_Jornada = C.ID_Jornada

    AND B.Dias_Trabajo = C.Dias_Trabajo

    AND C.Numero_Ciclo =
        ((B.ID_Contrato / 4) % C.Total_Ciclos) + 1;

GO

-- Validar la asignación
SELECT TOP 30 *
FROM dbo.vw_Asignacion_Ciclos
ORDER BY
    ID_Contrato,
    Fecha_Desde;

-- Distribución de modalidades y grupos de rotación

SELECT
    Codigo_PHT,
    Horas_Semanales,
    Dias_Trabajo,
    Grupo_Rotacion,

    COUNT(*) AS Registros_Historicos,

    COUNT(DISTINCT ID_Contrato)
        AS Total_Contratos

FROM dbo.vw_Asignacion_Ciclos

GROUP BY
    Codigo_PHT,
    Horas_Semanales,
    Dias_Trabajo,
    Grupo_Rotacion

ORDER BY
    Codigo_PHT,
    Horas_Semanales DESC,
    Dias_Trabajo,
    Grupo_Rotacion;

-- Validar cobertura de la asignación de ciclos

SELECT
    H.ID_Historial,
    H.ID_Contrato,
    J.Codigo_PHT,
    J.Horas_Semanales

FROM dbo.Historial_Laboral AS H

INNER JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada

WHERE J.Tipo_Jornada = N'Rotativa'
  AND J.Codigo_PHT IN ('FT', 'PT30')

  AND NOT EXISTS (

      SELECT 1
      FROM dbo.vw_Asignacion_Ciclos AS A
      WHERE A.ID_Historial = H.ID_Historial

  );

-- Generar programación diaria preliminar

GO

CREATE OR ALTER VIEW dbo.vw_Programacion_Diaria
AS

WITH Base AS (

    SELECT
        H.ID_Historial,
        H.ID_Contrato,
        H.ID_Jornada,
        H.ID_Instalacion,

        J.Codigo_PHT,
        J.Tipo_Jornada,
        J.Horas_Semanales,

        CA.Fecha,
        CA.Dia_Semana,
        CA.Es_Feriado,

        A.Grupo_Rotacion,

        A.ID_Patron_Domingo_Libre,
        A.ID_Patron_Domingo_Trabajado,

        DATEDIFF(
            DAY,
            CAST('20150105' AS DATE),
            DATEADD(DAY, 1 - CA.Dia_Semana, CA.Fecha)
        ) / 7 AS Numero_Semana,

        CASE
            WHEN FR.ID_Feriado_Regional IS NOT NULL
            THEN 1
            ELSE 0
        END AS Es_Feriado_Regional

    FROM dbo.Historial_Laboral AS H

    INNER JOIN dbo.Contratos AS C
        ON H.ID_Contrato = C.ID_Contrato

    INNER JOIN dbo.Jornadas AS J
        ON H.ID_Jornada = J.ID_Jornada

    INNER JOIN dbo.Instalaciones AS I
        ON H.ID_Instalacion = I.ID_Instalacion

    INNER JOIN dbo.Calendario AS CA
        ON CA.Fecha >= H.Fecha_Desde
        AND CA.Fecha <= COALESCE(
            H.Fecha_Hasta,
            CAST('20261231' AS DATE)
        )
        AND CA.Fecha >= C.Fecha_Ingreso
        AND CA.Fecha <= COALESCE(
            C.Fecha_Termino_Efectivo,
            CAST('20261231' AS DATE)
        )
        AND CA.Fecha <= '20261231'

    LEFT JOIN dbo.vw_Asignacion_Ciclos AS A
        ON H.ID_Historial = A.ID_Historial

    LEFT JOIN dbo.Feriados_Regionales AS FR
        ON I.ID_Region = FR.ID_Region
        AND CA.Fecha = FR.Fecha

),

Asignacion AS (

    SELECT
        B.*,
        P.ID_Patron

    FROM Base AS B

    INNER JOIN dbo.Patrones_Turnos AS P
        ON B.ID_Jornada = P.ID_Jornada
        AND P.Estado = 1

        AND (

            (
                B.Tipo_Jornada = N'Administrativa'
            )

            OR

            (
                B.Tipo_Jornada = N'Rotativa'
                AND B.Codigo_PHT = 'PT20'
            )

            OR

            (
                B.Tipo_Jornada = N'Rotativa'
                AND B.Codigo_PHT IN ('FT', 'PT30')

                AND P.ID_Patron =

                    CASE
                        WHEN
                            (B.Numero_Semana
                            + B.Grupo_Rotacion) % 2 = 0

                        THEN B.ID_Patron_Domingo_Libre

                        ELSE B.ID_Patron_Domingo_Trabajado
                    END
            )
        )

),

Horas AS (

    SELECT
        A.*,

        CASE A.Dia_Semana

            WHEN 1 THEN P.Horas_Lunes
            WHEN 2 THEN P.Horas_Martes
            WHEN 3 THEN P.Horas_Miercoles
            WHEN 4 THEN P.Horas_Jueves
            WHEN 5 THEN P.Horas_Viernes
            WHEN 6 THEN P.Horas_Sabado
            WHEN 7 THEN P.Horas_Domingo

        END AS Horas_Patron

    FROM Asignacion AS A

    INNER JOIN dbo.Patrones_Turnos AS P
        ON A.ID_Patron = P.ID_Patron

)

SELECT
    ID_Contrato,
    ID_Historial,
    ID_Patron,
    Fecha,

    CAST(
        CASE

            WHEN Tipo_Jornada = N'Administrativa'
             AND (
                    Es_Feriado = 1
                 OR Es_Feriado_Regional = 1
             )
            THEN 0

            ELSE Horas_Patron

        END AS DECIMAL(4,2)
    ) AS Horas_Programadas,

    CAST(
        CASE
            WHEN Horas_Patron = 0 THEN 1
            ELSE 0
        END AS BIT
    ) AS Es_Descanso,

    CAST(
        CASE
            WHEN Tipo_Jornada = N'Administrativa'
             AND Horas_Patron > 0
             AND (
                    Es_Feriado = 1
                 OR Es_Feriado_Regional = 1
             )
            THEN 1
            ELSE 0
        END AS BIT
    ) AS Es_Feriado_No_Trabajado

FROM Horas;

GO

-- Validar la programación preliminar
SELECT
    COUNT_BIG(*) AS Total_Registros,
    COUNT(DISTINCT ID_Contrato) AS Total_Contratos,
    MIN(Fecha) AS Primera_Fecha,
    MAX(Fecha) AS Ultima_Fecha
FROM dbo.vw_Programacion_Diaria;

-- Validación detectar duplicidades
SELECT
    ID_Contrato,
    Fecha,
    COUNT(*) AS Total_Registros

FROM dbo.vw_Programacion_Diaria

GROUP BY
    ID_Contrato,
    Fecha

HAVING COUNT(*) > 1;

-- Validar visualizar un contrato específico
SELECT
    T.*,
    C.Nombre_Dia,
    P.Codigo_Patron

FROM dbo.vw_Programacion_Diaria AS T

INNER JOIN dbo.Calendario AS C
    ON T.Fecha = C.Fecha

INNER JOIN dbo.Patrones_Turnos AS P
    ON T.ID_Patron = P.ID_Patron

WHERE T.ID_Contrato = 4
  AND T.Fecha BETWEEN '20261101' AND '20261130'

ORDER BY T.Fecha;

-- Validar los dos domingos libres mensuales
-- Detectar incumplimientos de descansos dominicales

SELECT
    T.ID_Contrato,
    C.Anio,
    C.Mes,

    COUNT(*) AS Dias_Registrados,

    SUM(
        CASE
            WHEN C.Dia_Semana = 7
            THEN 1
            ELSE 0
        END
    ) AS Total_Domingos,

    SUM(
        CASE
            WHEN C.Dia_Semana = 7
             AND T.Es_Descanso = 1
            THEN 1
            ELSE 0
        END
    ) AS Domingos_Libres

FROM dbo.vw_Programacion_Diaria AS T

INNER JOIN dbo.Calendario AS C
    ON T.Fecha = C.Fecha

INNER JOIN dbo.Historial_Laboral AS H
    ON T.ID_Historial = H.ID_Historial

INNER JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada

WHERE J.Tipo_Jornada = N'Rotativa'
  AND J.Codigo_PHT IN ('FT', 'PT30')

GROUP BY
    T.ID_Contrato,
    C.Anio,
    C.Mes

HAVING COUNT(*) = DAY(EOMONTH(MIN(T.Fecha)))

    AND SUM(
        CASE
            WHEN C.Dia_Semana = 7
             AND T.Es_Descanso = 1
            THEN 1
            ELSE 0
        END
    ) < 2;

-- Validar los días consecutivos de trabajo
-- Detectar períodos superiores a 6 días
-- consecutivos de trabajo programado

;WITH Dias_Trabajo AS (

    SELECT
        ID_Contrato,
        Fecha,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Contrato
            ORDER BY Fecha
        ) AS Numero_Fila

    FROM dbo.vw_Programacion_Diaria

    WHERE Horas_Programadas > 0

),

Secuencias AS (

    SELECT
        ID_Contrato,
        Fecha,

        DATEDIFF(DAY, '20150101', Fecha)
            - Numero_Fila AS Grupo_Secuencia

    FROM Dias_Trabajo

)

SELECT
    ID_Contrato,
    MIN(Fecha) AS Fecha_Inicio,
    MAX(Fecha) AS Fecha_Fin,
    COUNT(*) AS Dias_Consecutivos

FROM Secuencias

GROUP BY
    ID_Contrato,
    Grupo_Secuencia

HAVING COUNT(*) > 6

ORDER BY
    Dias_Consecutivos DESC,
    ID_Contrato;

-- Validar los PT20 rotativos
-- Detectar PT20 rotativos programados
-- fuera de los fines de semana

SELECT
    T.ID_Contrato,
    T.Fecha,
    C.Nombre_Dia,
    T.Horas_Programadas

FROM dbo.vw_Programacion_Diaria AS T

INNER JOIN dbo.Calendario AS C
    ON T.Fecha = C.Fecha

INNER JOIN dbo.Historial_Laboral AS H
    ON T.ID_Historial = H.ID_Historial

INNER JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada

WHERE J.Codigo_PHT = 'PT20'
  AND J.Tipo_Jornada = N'Rotativa'
  AND C.Dia_Semana BETWEEN 1 AND 5
  AND T.Horas_Programadas > 0;


-- Validar cumplimiento de horas semanales

;WITH Resumen_Semanal AS (

    SELECT
        T.ID_Contrato,

        DATEADD(
            DAY,
            1 - C.Dia_Semana,
            T.Fecha
        ) AS Inicio_Semana,

        COUNT(*) AS Dias_Registrados,

        COUNT(DISTINCT H.ID_Jornada)
            AS Total_Jornadas,

        COUNT(DISTINCT T.ID_Patron)
            AS Total_Patrones,

        MAX(J.Horas_Semanales)
            AS Horas_Contractuales,

        SUM(T.Horas_Programadas)
            AS Horas_Programadas,

        SUM(CAST(T.Es_Descanso AS INT))
            AS Dias_Descanso,

        SUM(CAST(T.Es_Feriado_No_Trabajado AS INT))
            AS Feriados_No_Trabajados

    FROM dbo.vw_Programacion_Diaria AS T

    INNER JOIN dbo.Calendario AS C
        ON T.Fecha = C.Fecha

    INNER JOIN dbo.Historial_Laboral AS H
        ON T.ID_Historial = H.ID_Historial

    INNER JOIN dbo.Jornadas AS J
        ON H.ID_Jornada = J.ID_Jornada

    GROUP BY
        T.ID_Contrato,
        DATEADD(
            DAY,
            1 - C.Dia_Semana,
            T.Fecha
        )

)

SELECT
    *,
    Horas_Programadas - Horas_Contractuales
        AS Diferencia_Horas

FROM Resumen_Semanal

WHERE Dias_Registrados = 7
  AND Total_Jornadas = 1
  AND Total_Patrones = 1
  AND Feriados_No_Trabajados = 0
  AND Horas_Programadas <> Horas_Contractuales;

-- Detectar duplicidad de programación diaria

SELECT
    ID_Contrato,
    Fecha,
    COUNT(*) AS Total_Registros

FROM dbo.vw_Programacion_Diaria

GROUP BY
    ID_Contrato,
    Fecha

HAVING COUNT(*) > 1;

-- Validar continuidad del patrón ante cambios
-- de horas semanales FT

SELECT
    A.ID_Contrato,
    A.Fecha_Desde,
    B.Fecha_Desde AS Fecha_Cambio,
    A.Horas_Semanales AS Horas_Anteriores,
    B.Horas_Semanales AS Horas_Nuevas

FROM dbo.vw_Asignacion_Ciclos AS A

INNER JOIN dbo.vw_Asignacion_Ciclos AS B
    ON A.ID_Contrato = B.ID_Contrato
    AND DATEADD(DAY, 1, A.Fecha_Hasta)
        = B.Fecha_Desde

WHERE A.Codigo_PHT = 'FT'
  AND B.Codigo_PHT = 'FT'
  AND A.Horas_Semanales <> B.Horas_Semanales

  AND (
       A.Grupo_Rotacion <> B.Grupo_Rotacion

    OR RIGHT(A.Patron_Domingo_Libre, 2)
       <> RIGHT(B.Patron_Domingo_Libre, 2)

    OR RIGHT(A.Patron_Domingo_Trabajado, 2)
       <> RIGHT(B.Patron_Domingo_Trabajado, 2)
  );

-- Identificar los tipos de instalaciones

SELECT
    Tipo_Instalacion,
    COUNT(*) AS Total_Instalaciones
FROM dbo.Instalaciones
GROUP BY Tipo_Instalacion
ORDER BY Tipo_Instalacion;

-- Identificar feriados irrenunciables recurrentes del comercio

ALTER TABLE dbo.Calendario

ADD Es_Irrenunciable_Comercio AS (

    CAST(
        CASE

            WHEN Es_Feriado = 1
             AND (
                    (Mes = 1 AND Dia_Mes = 1)
                 OR (Mes = 5 AND Dia_Mes = 1)
                 OR (Mes = 9 AND Dia_Mes IN (18, 19))
                 OR (Mes = 12 AND Dia_Mes = 25)
             )

            THEN 1
            ELSE 0

        END AS BIT
    )

) PERSISTED;

-- Validar la nueva columna
SELECT
    Anio,
    COUNT(*) AS Total_Irrenunciables
FROM dbo.Calendario
WHERE Es_Irrenunciable_Comercio = 1
GROUP BY Anio
ORDER BY Anio;

-- Identificar turnos rotativos afectados
-- por feriados irrenunciables

SELECT
    J.Codigo_PHT,
    I.Tipo_Instalacion,

    COUNT_BIG(*) AS Turnos_Afectados,

    COUNT(DISTINCT T.ID_Contrato)
        AS Contratos_Afectados,

    SUM(T.Horas_Programadas)
        AS Horas_Programadas

FROM dbo.vw_Programacion_Diaria AS T

INNER JOIN dbo.Calendario AS C
    ON T.Fecha = C.Fecha

INNER JOIN dbo.Historial_Laboral AS H
    ON T.ID_Historial = H.ID_Historial

INNER JOIN dbo.Jornadas AS J
    ON H.ID_Jornada = J.ID_Jornada

INNER JOIN dbo.Instalaciones AS I
    ON H.ID_Instalacion = I.ID_Instalacion

WHERE C.Es_Irrenunciable_Comercio = 1
  AND J.Tipo_Jornada = N'Rotativa'
  AND T.Horas_Programadas > 0

GROUP BY
    J.Codigo_PHT,
    I.Tipo_Instalacion

ORDER BY
    J.Codigo_PHT,
    I.Tipo_Instalacion;

-- Aplicar cierre de instalaciones durante
-- los feriados irrenunciables recurrentes

GO

CREATE OR ALTER VIEW dbo.vw_Programacion_Diaria_Ajustada
AS

SELECT
    T.ID_Contrato,
    T.ID_Historial,
    T.ID_Patron,
    T.Fecha,

    CAST(
        CASE
            WHEN C.Es_Irrenunciable_Comercio = 1
            THEN 0

            ELSE T.Horas_Programadas

        END AS DECIMAL(4,2)
    ) AS Horas_Programadas,

    T.Es_Descanso,

    CAST(
        CASE
            WHEN C.Es_Irrenunciable_Comercio = 1
             AND T.Es_Descanso = 0
            THEN 1

            ELSE T.Es_Feriado_No_Trabajado

        END AS BIT
    ) AS Es_Feriado_No_Trabajado

FROM dbo.vw_Programacion_Diaria AS T

INNER JOIN dbo.Calendario AS C
    ON T.Fecha = C.Fecha;

GO

-- Validar la programación ajustada
-- Confirmar la cantidad de registros
SELECT
    COUNT_BIG(*) AS Total_Registros,
    COUNT(DISTINCT ID_Contrato) AS Total_Contratos,
    SUM(Horas_Programadas) AS Total_Horas_Programadas
FROM dbo.vw_Programacion_Diaria_Ajustada;

-- Validar que nadie trabaje durante los feriados irrenunciables
SELECT
    T.*
FROM dbo.vw_Programacion_Diaria_Ajustada AS T

INNER JOIN dbo.Calendario AS C
    ON T.Fecha = C.Fecha

WHERE C.Es_Irrenunciable_Comercio = 1
  AND T.Horas_Programadas > 0;

-- Comparar las horas antes y después del ajuste
-- Cuantificar el impacto del cierre de instalaciones

SELECT
    SUM(B.Horas_Programadas)
        AS Horas_Antes,

    SUM(A.Horas_Programadas)
        AS Horas_Despues,

    SUM(
        B.Horas_Programadas - A.Horas_Programadas
    ) AS Horas_Reducidas,

    SUM(
        CASE
            WHEN B.Horas_Programadas > A.Horas_Programadas
            THEN 1
            ELSE 0
        END
    ) AS Turnos_Ajustados

FROM dbo.vw_Programacion_Diaria AS B

INNER JOIN dbo.vw_Programacion_Diaria_Ajustada AS A
    ON B.ID_Contrato = A.ID_Contrato
    AND B.Fecha = A.Fecha;

-- Validar la clasificación de los días
-- Detectar inconsistencias en la programación ajustada

SELECT *
FROM dbo.vw_Programacion_Diaria_Ajustada

WHERE NOT (

    (
        Es_Descanso = 1
        AND Horas_Programadas = 0
        AND Es_Feriado_No_Trabajado = 0
    )

    OR

    (
        Es_Descanso = 0
        AND Es_Feriado_No_Trabajado = 1
        AND Horas_Programadas = 0
    )

    OR

    (
        Es_Descanso = 0
        AND Es_Feriado_No_Trabajado = 0
        AND Horas_Programadas > 0
    )

);

-- Verificar que la tabla esté vacía
SELECT COUNT_BIG(*) AS Total_Registros
FROM dbo.Turnos_Programados;

-- Carga masiva de turnos programados

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF EXISTS (
        SELECT 1
        FROM dbo.Turnos_Programados
    )
    BEGIN
        THROW 50001,
            'La tabla Turnos_Programados no está vacía.',
            1;
    END;

    INSERT INTO dbo.Turnos_Programados (
        ID_Contrato,
        ID_Historial,
        ID_Patron,
        Fecha,
        Horas_Programadas,
        Es_Descanso,
        Es_Feriado_No_Trabajado
    )

    SELECT
        ID_Contrato,
        ID_Historial,
        ID_Patron,
        Fecha,
        Horas_Programadas,
        Es_Descanso,
        Es_Feriado_No_Trabajado

    FROM dbo.vw_Programacion_Diaria_Ajustada;

    IF (
        SELECT COUNT_BIG(*)
        FROM dbo.Turnos_Programados
    ) <> 699012
    BEGIN
        THROW 50002,
            'La cantidad de registros no coincide.',
            1;
    END;

    COMMIT TRANSACTION;

    PRINT 'Carga de turnos finalizada correctamente.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

-- -- Validar la carga de turnos programados

SELECT
    COUNT_BIG(*) AS Total_Registros,

    COUNT(DISTINCT ID_Contrato)
        AS Total_Contratos,

    MIN(Fecha) AS Primera_Fecha,

    MAX(Fecha) AS Ultima_Fecha,

    SUM(Horas_Programadas)
        AS Total_Horas_Programadas,

    SUM(CAST(Es_Descanso AS INT))
        AS Dias_Descanso,

    SUM(CAST(Es_Feriado_No_Trabajado AS INT))
        AS Feriados_No_Trabajados

FROM dbo.Turnos_Programados;

-- Distribución de los registros diarios
-- Clasificar los registros de programación

SELECT
    CASE
        WHEN Es_Descanso = 1
            THEN N'Descanso semanal'

        WHEN Es_Feriado_No_Trabajado = 1
            THEN N'Feriado no trabajado'

        ELSE N'Jornada programada'

    END AS Clasificacion,

    COUNT_BIG(*) AS Total_Registros,

    SUM(Horas_Programadas) AS Total_Horas

FROM dbo.Turnos_Programados

GROUP BY
    CASE
        WHEN Es_Descanso = 1
            THEN N'Descanso semanal'

        WHEN Es_Feriado_No_Trabajado = 1
            THEN N'Feriado no trabajado'

        ELSE N'Jornada programada'
    END;

-- Revisar la población disponible
-- Identificar población y jornadas disponibles
-- para la generación de absentismos

SELECT
    C.Anio,

    COUNT(DISTINCT T.ID_Contrato)
        AS Total_Contratos,

    COUNT(DISTINCT CT.ID_Colaborador)
        AS Total_Colaboradores,

    COUNT_BIG(*) AS Dias_Contractuales,

    SUM(
        CASE
            WHEN T.Horas_Programadas > 0
            THEN 1
            ELSE 0
        END
    ) AS Jornadas_Programadas,

    SUM(T.Horas_Programadas)
        AS Total_Horas_Programadas

FROM dbo.Turnos_Programados AS T

INNER JOIN dbo.Calendario AS C
    ON T.Fecha = C.Fecha

INNER JOIN dbo.Contratos AS CT
    ON T.ID_Contrato = CT.ID_Contrato

GROUP BY C.Anio

ORDER BY C.Anio;

-- Revisar estructura de la tabla Absentismos

EXEC sp_help 'dbo.Absentismos';

-- Confirmar cantidad de registros existentes

SELECT COUNT(*) AS Total_Absentismos
FROM dbo.Absentismos;

-- Clasificar contratos según antigüedad al cierre
-- de su período laboral simulado

;WITH Antiguedad AS (

    SELECT
        ID_Contrato,
        ID_Colaborador,
        Fecha_Ingreso,

        CASE
            WHEN Fecha_Termino_Efectivo IS NULL
              OR Fecha_Termino_Efectivo > '20261231'
            THEN CAST('20261231' AS DATE)
            ELSE Fecha_Termino_Efectivo
        END AS Fecha_Corte

    FROM dbo.Contratos

    WHERE Fecha_Ingreso <= '20261231'

),

Clasificacion AS (

    SELECT
        ID_Contrato,
        ID_Colaborador,

        CASE

            WHEN Fecha_Corte < DATEADD(YEAR, 1, Fecha_Ingreso)
                THEN N'Menos de 1 año'

            WHEN Fecha_Corte < DATEADD(YEAR, 2, Fecha_Ingreso)
                THEN N'1 a menos de 2 años'

            WHEN Fecha_Corte < DATEADD(YEAR, 3, Fecha_Ingreso)
                THEN N'2 a menos de 3 años'

            WHEN Fecha_Corte < DATEADD(YEAR, 5, Fecha_Ingreso)
                THEN N'3 a menos de 5 años'

            ELSE N'5 años o más'

        END AS Tramo_Antiguedad

    FROM Antiguedad

)

SELECT
    Tramo_Antiguedad,
    COUNT(*) AS Total_Contratos,
    COUNT(DISTINCT ID_Colaborador) AS Total_Colaboradores

FROM Clasificacion

GROUP BY Tramo_Antiguedad

ORDER BY
    CASE Tramo_Antiguedad
        WHEN N'Menos de 1 año' THEN 1
        WHEN N'1 a menos de 2 años' THEN 2
        WHEN N'2 a menos de 3 años' THEN 3
        WHEN N'3 a menos de 5 años' THEN 4
        ELSE 5
    END;

-- Validación final de las tablas
SELECT
    name AS Nombre_Tabla
FROM sys.tables
ORDER BY name;

-- Validar estructura de solicitudes de vacaciones

SELECT TOP 0 *
FROM dbo.Solicitudes_Vacaciones;

-- Validar estructura de absentismos

SELECT TOP 0 *
FROM dbo.Absentismos;

-- Confirmar los registros de turnos

SELECT COUNT_BIG(*) AS Total_Turnos
FROM dbo.Turnos_Programados;

-- Crear la tabla Solicitudes_Vacaciones
CREATE TABLE dbo.Solicitudes_Vacaciones (

    ID_Solicitud_Vacaciones INT IDENTITY(1,1)
        PRIMARY KEY,

    ID_Contrato INT NOT NULL,

    Fecha_Solicitud DATE NOT NULL,

    Fecha_Inicio DATE NOT NULL,

    Fecha_Fin DATE NOT NULL,

    Dias_Corridos AS (
        DATEDIFF(DAY, Fecha_Inicio, Fecha_Fin) + 1
    ) PERSISTED,

    Dias_Habiles_Solicitados INT NOT NULL,

    Es_Planificado BIT NOT NULL,

    Origen_Registro NVARCHAR(50) NOT NULL,

    CONSTRAINT FK_Solicitudes_Vacaciones_Contratos
        FOREIGN KEY (ID_Contrato)
        REFERENCES dbo.Contratos(ID_Contrato),

    CONSTRAINT CK_Solicitudes_Vacaciones_Fechas
        CHECK (Fecha_Fin >= Fecha_Inicio),

    CONSTRAINT CK_Solicitudes_Vacaciones_Solicitud
        CHECK (Fecha_Solicitud <= Fecha_Inicio),

    CONSTRAINT CK_Solicitudes_Vacaciones_Dias
        CHECK (
            Dias_Habiles_Solicitados > 0
            AND Dias_Habiles_Solicitados <= Dias_Corridos
        ),

    CONSTRAINT CK_Solicitudes_Vacaciones_Origen
        CHECK (
            (Origen_Registro = N'Automático'
             AND Es_Planificado = 1)
            OR
            (Origen_Registro = N'Manual'
             AND Es_Planificado = 0)
        ),

    CONSTRAINT UQ_Solicitudes_Vacaciones
        UNIQUE (ID_Contrato, Fecha_Inicio, Fecha_Fin)

);
GO

-- Relacionar la nueva tabla con Absentismos
IF COL_LENGTH(
    'dbo.Absentismos',
    'ID_Solicitud_Vacaciones'
) IS NULL

BEGIN

    ALTER TABLE dbo.Absentismos
    ADD ID_Solicitud_Vacaciones INT NULL;

END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = 'FK_Absentismos_Solicitudes_Vacaciones'
      AND parent_object_id = OBJECT_ID('dbo.Absentismos')
)

BEGIN

    ALTER TABLE dbo.Absentismos

    ADD CONSTRAINT FK_Absentismos_Solicitudes_Vacaciones

        FOREIGN KEY (ID_Solicitud_Vacaciones)

        REFERENCES dbo.Solicitudes_Vacaciones (
            ID_Solicitud_Vacaciones
        );

END;
GO

-- Validar nuevamente
SELECT COUNT(*) AS Total_Tablas
FROM sys.tables;

SELECT TOP 0 *
FROM dbo.Solicitudes_Vacaciones;

SELECT TOP 0 *
FROM dbo.Absentismos;

SELECT COUNT_BIG(*) AS Total_Turnos
FROM dbo.Turnos_Programados;