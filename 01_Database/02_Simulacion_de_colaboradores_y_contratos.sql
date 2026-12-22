USE PeopleAnalytics;
GO

SELECT 'Regiones' AS Tabla, COUNT(*) AS Total_Registros
FROM dbo.Regiones

UNION ALL

SELECT 'Instalaciones', COUNT(*)
FROM dbo.Instalaciones

UNION ALL

SELECT 'Departamentos', COUNT(*)
FROM dbo.Departamentos

UNION ALL

SELECT 'Cargos', COUNT(*)
FROM dbo.Cargos

UNION ALL

SELECT 'Colaboradores', COUNT(*)
FROM dbo.Colaboradores;

USE PeopleAnalytics;
GO

-- Para consulta de estructura, propiedades y reglas de funcionamiento.
EXEC sp_help 'dbo.Instalaciones';

-- Para consulta las restricciones de nuestra tabla.
EXEC sp_helpconstraint 'dbo.Instalaciones';


-- Para consultar los identificadores de las regiones y departamentos, además de los tipos de instalaciones permitidos.
SELECT *
FROM dbo.Regiones;

SELECT *
FROM dbo.Departamentos;

SELECT
    name AS Nombre_Restriccion,
    definition AS Regla_Validacion
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('dbo.Instalaciones');



-- Carga de instalaciones de la empresa ficticia

INSERT INTO dbo.Instalaciones (
    ID_Region,
    Nombre_Instalacion,
    Ciudad,
    Tipo_Instalacion,
    Fecha_Apertura
)
VALUES
-- Región Metropolitana
(7, N'Oficina Corporativa Santiago', N'Santiago',
    N'Oficina Central', '2015-03-01'),

(7, N'Centro Logístico Pudahuel', N'Pudahuel',
    N'Centro de Distribución', '2017-06-01'),

(7, N'Sucursal Maipú', N'Maipú',
    N'Sucursal', '2018-04-15'),

(7, N'Sucursal La Florida', N'La Florida',
    N'Sucursal', '2019-08-01'),

(7, N'Sucursal Quilicura', N'Quilicura',
    N'Sucursal', '2020-03-01'),

(7, N'Sucursal Puente Alto', N'Puente Alto',
    N'Sucursal', '2021-05-10'),

-- Región de Valparaíso
(6, N'Sucursal Valparaíso', N'Valparaíso',
    N'Sucursal', '2017-09-01'),

(6, N'Sucursal Viña del Mar', N'Viña del Mar',
    N'Sucursal', '2018-11-15'),

(6, N'Sucursal Quilpué', N'Quilpué',
    N'Sucursal', '2022-02-01'),

-- Región de O'Higgins
(8, N'Sucursal Rancagua', N'Rancagua',
    N'Sucursal', '2019-04-01'),

(8, N'Sucursal San Fernando', N'San Fernando',
    N'Sucursal', '2023-03-15'),

-- Región del Maule
(9, N'Sucursal Talca', N'Talca',
    N'Sucursal', '2020-07-01'),

(9, N'Sucursal Curicó', N'Curicó',
    N'Sucursal', '2024-06-01'),

-- Región del Biobío
(11, N'Centro Logístico Concepción', N'Concepción',
    N'Centro de Distribución', '2018-05-01'),

(11, N'Sucursal Los Ángeles', N'Los Ángeles',
    N'Sucursal', '2025-03-01');

-- Consultar las instalaciones definidas
SELECT *
FROM dbo.Instalaciones
ORDER BY ID_Instalacion;


-- Distribución Geográfica
SELECT
    r.Nombre_Region,
    COUNT(i.ID_Instalacion) AS Total_Instalaciones
FROM dbo.Regiones AS r
INNER JOIN dbo.Instalaciones AS i
    ON r.ID_Region = i.ID_Region
GROUP BY r.Nombre_Region
ORDER BY Total_Instalaciones DESC;

-- Consultar estructura de la tabla Cargos

EXEC sp_help 'dbo.Cargos';

-- Consultar reglas de validación de Cargos

SELECT
    name AS Nombre_Restriccion,
    definition AS Regla_Validacion
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('dbo.Cargos');


-- Carga de cargos por departamento

INSERT INTO dbo.Cargos (
    ID_Departamento,
    Nombre_Cargo,
    Nivel_Cargo
)
VALUES

-- 1. Operaciones
(1, N'Gerente de Operaciones', N'Gerencia'),
(1, N'Jefe de Instalación', N'Jefatura'),
(1, N'Supervisor de Operaciones', N'Supervisión'),
(1, N'Operador de Servicios', N'Operativo'),

-- 2. Comercial
(2, N'Gerente Comercial', N'Gerencia'),
(2, N'Supervisor Comercial', N'Supervisión'),
(2, N'Ejecutivo de Ventas', N'Profesional'),
(2, N'Asistente Comercial', N'Administrativo'),

-- 3. Logística
(3, N'Jefe de Logística', N'Jefatura'),
(3, N'Supervisor de Bodega', N'Supervisión'),
(3, N'Operario de Bodega', N'Operativo'),
(3, N'Administrativo de Logística', N'Administrativo'),

-- 4. Recursos Humanos
(4, N'Jefe de RRHH', N'Jefatura'),
(4, N'Analista de Remuneraciones', N'Profesional'),
(4, N'Analista de Gestión de Personas', N'Profesional'),

-- 5. Finanzas
(5, N'Jefe de Finanzas', N'Jefatura'),
(5, N'Analista Contable', N'Profesional'),
(5, N'Analista de Control de Gestión', N'Profesional'),

-- 6. Tecnología
(6, N'Jefe de Tecnología', N'Jefatura'),
(6, N'Analista de Sistemas', N'Profesional'),
(6, N'Analista de Soporte TI', N'Profesional'),

-- 7. Administración
(7, N'Coordinador Administrativo', N'Supervisión'),
(7, N'Asistente Administrativo', N'Administrativo'),

-- 8. Mantenimiento
(8, N'Supervisor de Mantenimiento', N'Supervisión'),
(8, N'Técnico de Mantenimiento', N'Operativo');

-- Consultar cargos registrados

SELECT *
FROM dbo.Cargos
ORDER BY ID_Cargo;

-- Distribución de cargos por departamento

SELECT
    d.Nombre_Departamento,
    COUNT(c.ID_Cargo) AS Total_Cargos
FROM dbo.Departamentos AS d
INNER JOIN dbo.Cargos AS c
    ON d.ID_Departamento = c.ID_Departamento
GROUP BY d.Nombre_Departamento
ORDER BY Total_Cargos DESC;

-- Distribución por nivel jerárquico

SELECT
    Nivel_Cargo,
    COUNT(*) AS Total_Cargos
FROM dbo.Cargos
GROUP BY Nivel_Cargo
ORDER BY
    CASE Nivel_Cargo
        WHEN 'Gerencia' THEN 1
        WHEN 'Jefatura' THEN 2
        WHEN 'Supervisión' THEN 3
        WHEN 'Profesional' THEN 4
        WHEN 'Administrativo' THEN 5
        WHEN 'Operativo' THEN 6
        ELSE 7
    END;

-- Consultar estructura de la tabla Colaboradores

EXEC sp_help 'dbo.Colaboradores';

-- Incorporar identificador personal sintético

ALTER TABLE dbo.Colaboradores
ADD Codigo_Persona VARCHAR(15) NOT NULL;

-- Garantizar la unicidad del código personal

ALTER TABLE dbo.Colaboradores
ADD CONSTRAINT UQ_Codigo_Persona
UNIQUE (Codigo_Persona);

EXEC sp_help 'dbo.Colaboradores';

-- Generación de 750 filas consecutivas

SELECT TOP (750)
    ROW_NUMBER() OVER (
        ORDER BY a.object_id, b.object_id
    ) AS Numero
FROM sys.all_objects AS a
CROSS JOIN sys.all_objects AS b
ORDER BY Numero;

-- Generación del código personal sintético

SELECT TOP (750)
    ROW_NUMBER() OVER (
        ORDER BY a.object_id, b.object_id
    ) AS Numero,

    CONCAT(
        'COL',
        RIGHT(
            '0000' + CAST(
                ROW_NUMBER() OVER (
                    ORDER BY a.object_id, b.object_id
                ) AS VARCHAR(4)
            ), 4
        )
    ) AS Codigo_Persona

FROM sys.all_objects AS a
CROSS JOIN sys.all_objects AS b
ORDER BY Numero;

-- Generación de códigos personales mediante CTE

;WITH Numeracion AS (
    SELECT TOP (750)
        ROW_NUMBER() OVER (
            ORDER BY a.object_id, b.object_id
        ) AS Numero
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
    ORDER BY Numero
)

SELECT
    Numero,
    CONCAT(
        'COL',
        RIGHT('0000' + CAST(Numero AS VARCHAR(4)), 4)
    ) AS Codigo_Persona
FROM Numeracion
ORDER BY Numero;

-- Validación de códigos personales generados

;WITH Numeracion AS (
    SELECT TOP (750)
        ROW_NUMBER() OVER (
            ORDER BY a.object_id, b.object_id
        ) AS Numero
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
    ORDER BY Numero
),
Codigos AS (
    SELECT
        CONCAT(
            'COL',
            RIGHT('0000' + CAST(Numero AS VARCHAR(4)), 4)
        ) AS Codigo_Persona
    FROM Numeracion
)

SELECT
    COUNT(*) AS Total_Registros,
    COUNT(DISTINCT Codigo_Persona) AS Codigos_Unicos,
    COUNT(*) - COUNT(DISTINCT Codigo_Persona) AS Duplicados
FROM Codigos;

-- Prueba de generación de nombres y apellidos

;WITH Numeracion AS (
    SELECT TOP (20)
        ROW_NUMBER() OVER (
            ORDER BY object_id
        ) AS Numero
    FROM sys.all_objects
)

SELECT
    Numero,

    CONCAT(
        'COL',
        RIGHT('0000' + CAST(Numero AS VARCHAR(4)), 4)
    ) AS Codigo_Persona,

    CHOOSE(
        ABS(CAST(CHECKSUM(NEWID()) AS BIGINT)) % 10 + 1,
        N'María',
        N'Carlos',
        N'Francisca',
        N'Felipe',
        N'Camila',
        N'Diego',
        N'Valentina',
        N'Javier',
        N'Andrea',
        N'Sebastián'
    ) AS Nombre,

    CHOOSE(
        ABS(CAST(CHECKSUM(NEWID()) AS BIGINT)) % 10 + 1,
        N'González',
        N'Muñoz',
        N'Rojas',
        N'Díaz',
        N'Pérez',
        N'Soto',
        N'Contreras',
        N'Silva',
        N'Martínez',
        N'Sepúlveda'
    ) AS Apellido

FROM Numeracion
ORDER BY Numero;

-- Eliminar la tabla temporal si ya existe

DROP TABLE IF EXISTS #Datos_Aleatorios;

-- Generar números aleatorios para 20 colaboradores

;WITH Numeracion AS (
    SELECT TOP (20)
        ROW_NUMBER() OVER (
            ORDER BY object_id
        ) AS Numero
    FROM sys.all_objects
    ORDER BY Numero
)

SELECT
    Numero,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 10 + 1 AS Indice_Nombre,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 10 + 1 AS Indice_Apellido

INTO #Datos_Aleatorios

FROM Numeracion;

SELECT *
FROM #Datos_Aleatorios
ORDER BY Numero;

-- Generación de nombres y apellidos corregida

SELECT
    Numero,

    CONCAT(
        'COL',
        RIGHT('0000' + CAST(Numero AS VARCHAR(4)), 4)
    ) AS Codigo_Persona,

    CHOOSE(
        Indice_Nombre,
        N'María',
        N'Carlos',
        N'Francisca',
        N'Felipe',
        N'Camila',
        N'Diego',
        N'Valentina',
        N'Javier',
        N'Andrea',
        N'Sebastián'
    ) AS Nombre,

    CHOOSE(
        Indice_Apellido,
        N'González',
        N'Muñoz',
        N'Rojas',
        N'Díaz',
        N'Pérez',
        N'Soto',
        N'Contreras',
        N'Silva',
        N'Martínez',
        N'Sepúlveda'
    ) AS Apellido

FROM #Datos_Aleatorios
ORDER BY Numero;


-- Eliminar  la restricción anterior
ALTER TABLE dbo.Colaboradores
DROP CONSTRAINT CK_Genero;

-- Renombrar la columna
EXEC sp_rename
    'dbo.Colaboradores.Genero',
    'Sexo',
    'COLUMN';

-- Crear nueva restrincción
ALTER TABLE dbo.Colaboradores
ADD CONSTRAINT CK_Sexo
CHECK (Sexo IN (N'Femenino', N'Masculino'));

EXEC sp_help 'dbo.Colaboradores';

-- Generación de la población sintética base

DROP TABLE IF EXISTS #Base_Colaboradores;

;WITH Numeracion AS (
    SELECT TOP (750)
        ROW_NUMBER() OVER (
            ORDER BY a.object_id, b.object_id
        ) AS Numero
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
    ORDER BY Numero
)

SELECT
    Numero,

    CONCAT(
        'COL',
        RIGHT('0000' + CAST(Numero AS VARCHAR(4)), 4)
    ) AS Codigo_Persona,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 20 + 1 AS Indice_Nombre,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        % 30 + 1 AS Indice_Apellido,

    ROW_NUMBER() OVER (
        ORDER BY NEWID()
    ) AS Orden_Sexo,

    ROW_NUMBER() OVER (
        ORDER BY NEWID()
    ) AS Orden_Edad,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Valor_Fecha

INTO #Base_Colaboradores

FROM Numeracion;

-- Clasificación por sexo y rango etario

SELECT
    Numero,
    Codigo_Persona,

    CASE
        WHEN Orden_Sexo <= 390 THEN N'Femenino'
        ELSE N'Masculino'
    END AS Sexo,

    CASE
        WHEN Orden_Edad <= 225 THEN '18-25'
        WHEN Orden_Edad <= 488 THEN '26-35'
        WHEN Orden_Edad <= 638 THEN '36-45'
        WHEN Orden_Edad <= 713 THEN '46-55'
        ELSE '56-65'
    END AS Rango_Etario

FROM #Base_Colaboradores
ORDER BY Numero;

-- Validación de la distribución por sexo

;WITH Clasificacion AS (
    SELECT
        Codigo_Persona,
        CASE
            WHEN Orden_Sexo <= 390 THEN N'Femenino'
            ELSE N'Masculino'
        END AS Sexo
    FROM #Base_Colaboradores
)

SELECT
    Sexo,
    COUNT(*) AS Total_Colaboradores,
    COUNT(*) * 100.0 / 750 AS Porcentaje
FROM Clasificacion
GROUP BY Sexo;

-- Preparación de datos demográficos

DROP TABLE IF EXISTS #Datos_Personales;

SELECT
    Numero,
    Codigo_Persona,
    Indice_Nombre,
    Indice_Apellido,
    Valor_Fecha,

    CASE
        WHEN Orden_Sexo <= 390 THEN N'Femenino'
        ELSE N'Masculino'
    END AS Sexo,

    CASE
        WHEN Orden_Edad <= 225
            THEN 18 + Valor_Fecha % 8

        WHEN Orden_Edad <= 488
            THEN 26 + Valor_Fecha % 10

        WHEN Orden_Edad <= 638
            THEN 36 + Valor_Fecha % 10

        WHEN Orden_Edad <= 713
            THEN 46 + Valor_Fecha % 10

        ELSE 56 + Valor_Fecha % 10
    END AS Edad

INTO #Datos_Personales

FROM #Base_Colaboradores;

-- Generación definitiva de colaboradores sintéticos

DROP TABLE IF EXISTS #Colaboradores_Sinteticos;

SELECT
    Codigo_Persona,

    CASE
        WHEN Sexo = N'Femenino' THEN
            CHOOSE(
                Indice_Nombre,
                N'María', N'Francisca', N'Camila',
                N'Valentina', N'Andrea', N'Carolina',
                N'Daniela', N'Gabriela', N'Paula',
                N'Constanza', N'Fernanda', N'Catalina',
                N'Natalia', N'Isabel', N'Patricia',
                N'Claudia', N'Antonia', N'Javiera',
                N'Sofía', N'Romina'
            )
        ELSE
            CHOOSE(
                Indice_Nombre,
                N'Carlos', N'Felipe', N'Diego',
                N'Javier', N'Sebastián', N'Cristian',
                N'Rodrigo', N'Andrés', N'Pablo',
                N'Francisco', N'Matías', N'Nicolás',
                N'Gonzalo', N'Miguel', N'José',
                N'Juan', N'Gabriel', N'Ignacio',
                N'Daniel', N'Alejandro'
            )
    END AS Nombre,

    CHOOSE(
        Indice_Apellido,
        N'González', N'Muñoz', N'Rojas',
        N'Díaz', N'Pérez', N'Soto',
        N'Contreras', N'Silva', N'Martínez',
        N'Sepúlveda', N'Morales', N'Rodríguez',
        N'López', N'Fuentes', N'Hernández',
        N'Torres', N'Araya', N'Flores',
        N'Espinoza', N'Valenzuela', N'Castillo',
        N'Ramírez', N'Reyes', N'Gutiérrez',
        N'Castro', N'Vargas', N'Álvarez',
        N'Vásquez', N'Fernández', N'Tapia'
    ) AS Apellido,

    DATEADD(
        DAY,
        CAST(Valor_Fecha % 365 AS INT),
        DATEFROMPARTS(2026 - CAST(Edad AS INT), 1, 1)
    ) AS Fecha_Nacimiento,

    Sexo

INTO #Colaboradores_Sinteticos

FROM #Datos_Personales;

-- Visualización de colaboradores generados

SELECT *
FROM #Colaboradores_Sinteticos
ORDER BY Codigo_Persona;

-- Auditoría de colaboradores sintéticos

SELECT
    COUNT(*) AS Total_Registros,

    COUNT(DISTINCT Codigo_Persona)
        AS Codigos_Unicos,

    COUNT(*) - COUNT(DISTINCT Codigo_Persona)
        AS Duplicados,

    COUNT(*) - COUNT(Nombre)
        AS Nombres_Nulos,

    COUNT(*) - COUNT(Apellido)
        AS Apellidos_Nulos,

    COUNT(*) - COUNT(Fecha_Nacimiento)
        AS Fechas_Nulas,

    COUNT(*) - COUNT(Sexo)
        AS Sexo_Nulo,

    MIN(DATEDIFF(YEAR, Fecha_Nacimiento, '20261231'))
        AS Edad_Minima,

    MAX(DATEDIFF(YEAR, Fecha_Nacimiento, '20261231'))
        AS Edad_Maxima

FROM #Colaboradores_Sinteticos;

-- Carga definitiva de los 750 colaboradores

INSERT INTO dbo.Colaboradores (
    Codigo_Persona,
    Nombre,
    Apellido,
    Fecha_Nacimiento,
    Sexo
)
SELECT
    Codigo_Persona,
    Nombre,
    Apellido,
    Fecha_Nacimiento,
    Sexo
FROM #Colaboradores_Sinteticos;

-- Validación de la tabla definitiva

-- Consultar colaboradores registrados

SELECT *
FROM dbo.Colaboradores
ORDER BY ID_Colaborador;

-- Validación de registros definitivos

SELECT
    COUNT(*) AS Total_Colaboradores,
    COUNT(DISTINCT ID_Colaborador) AS IDs_Unicos,
    COUNT(DISTINCT Codigo_Persona) AS Codigos_Unicos
FROM dbo.Colaboradores;

-- Distribución de colaboradores por rango etario

;WITH Edades AS (
    SELECT
        ID_Colaborador,
        DATEDIFF(
            YEAR,
            Fecha_Nacimiento,
            '20261231'
        ) AS Edad
    FROM dbo.Colaboradores
),
Clasificacion AS (
    SELECT
        ID_Colaborador,
        CASE
            WHEN Edad BETWEEN 18 AND 25 THEN '18-25'
            WHEN Edad BETWEEN 26 AND 35 THEN '26-35'
            WHEN Edad BETWEEN 36 AND 45 THEN '36-45'
            WHEN Edad BETWEEN 46 AND 55 THEN '46-55'
            WHEN Edad BETWEEN 56 AND 65 THEN '56-65'
            ELSE 'Fuera de rango'
        END AS Rango_Etario
    FROM Edades
)

SELECT
    Rango_Etario,
    COUNT(*) AS Total_Colaboradores,
    ROUND(COUNT(*) * 100.0 / 750, 2) AS Porcentaje
FROM Clasificacion
GROUP BY Rango_Etario
ORDER BY Rango_Etario;

-- Creación del catálogo de tipos de contrato

CREATE TABLE dbo.Tipos_Contrato (

    ID_Tipo_Contrato INT IDENTITY(1,1)
        PRIMARY KEY,

    Nombre_Tipo_Contrato NVARCHAR(50)
        NOT NULL UNIQUE,

    Descripcion NVARCHAR(250)
        NOT NULL,

    Estado BIT NOT NULL DEFAULT 1

);

-- Carga de tipos de contrato

INSERT INTO dbo.Tipos_Contrato (
    Nombre_Tipo_Contrato,
    Descripcion
)
VALUES
(
    N'Indefinido',
    N'Relación laboral sin fecha de término pactada'
),
(
    N'Plazo fijo',
    N'Relación laboral con fecha de término pactada'
),
(
    N'Obra o faena',
    N'Relación laboral asociada a una obra o servicio específico'
);


-- Validacion
SELECT *
FROM dbo.Tipos_Contrato
ORDER BY ID_Tipo_Contrato;

-- Inactivar tipo de contrato no utilizado

UPDATE dbo.Tipos_Contrato
SET Estado = 0
WHERE ID_Tipo_Contrato = 3;

SELECT *
FROM dbo.Tipos_Contrato
ORDER BY ID_Tipo_Contrato;

-- Creación del catálogo de motivos de desvinculación

CREATE TABLE dbo.Motivos_Desvinculacion (

    ID_Motivo_Desvinculacion INT IDENTITY(1,1)
        PRIMARY KEY,

    Nombre_Motivo NVARCHAR(150)
        NOT NULL UNIQUE,

    Referencia_Legal VARCHAR(30)
        NOT NULL UNIQUE,

    Clasificacion_Salida NVARCHAR(30)
        NOT NULL,

    Estado BIT NOT NULL DEFAULT 1,

    CONSTRAINT CK_Clasificacion_Salida
    CHECK (
        Clasificacion_Salida IN (
            N'Voluntaria',
            N'Involuntaria',
            N'Contractual',
            N'Consensuada',
            N'Otras causas'
        )
    )
);

-- Carga de motivos de desvinculación

INSERT INTO dbo.Motivos_Desvinculacion (
    Nombre_Motivo,
    Referencia_Legal,
    Clasificacion_Salida
)
VALUES
(
    N'Mutuo acuerdo',
    '159 N1',
    N'Consensuada'
),
(
    N'Renuncia voluntaria',
    '159 N2',
    N'Voluntaria'
),
(
    N'Fallecimiento del trabajador',
    '159 N3',
    N'Otras causas'
),
(
    N'Vencimiento de plazo fijo',
    '159 N4',
    N'Contractual'
),
(
    N'Inasistencia injustificada',
    '160 N3',
    N'Involuntaria'
),
(
    N'Incumplimiento grave de obligaciones',
    '160 N7',
    N'Involuntaria'
),
(
    N'Necesidades de la empresa',
    '161 INC1',
    N'Involuntaria'
);

-- Consultar motivos de desvinculación

SELECT *
FROM dbo.Motivos_Desvinculacion
ORDER BY ID_Motivo_Desvinculacion;

-- Creación de la tabla Contratos

CREATE TABLE dbo.Contratos (

    ID_Contrato INT IDENTITY(1,1)
        PRIMARY KEY,

    ID_Colaborador INT NOT NULL,

    ID_Tipo_Contrato INT NOT NULL,

    Fecha_Ingreso DATE NOT NULL,

    Fecha_Vencimiento_Pactado DATE NULL,

    Fecha_Termino_Efectivo DATE NULL,

    ID_Motivo_Desvinculacion INT NULL,

    -- Claves foráneas

    CONSTRAINT FK_Contratos_Colaboradores
        FOREIGN KEY (ID_Colaborador)
        REFERENCES dbo.Colaboradores(ID_Colaborador),

    CONSTRAINT FK_Contratos_Tipos
        FOREIGN KEY (ID_Tipo_Contrato)
        REFERENCES dbo.Tipos_Contrato(ID_Tipo_Contrato),

    CONSTRAINT FK_Contratos_Motivos
        FOREIGN KEY (ID_Motivo_Desvinculacion)
        REFERENCES dbo.Motivos_Desvinculacion(
            ID_Motivo_Desvinculacion
        ),

    -- Restricciones de fechas

    CONSTRAINT CK_Contrato_Vencimiento
        CHECK (
            Fecha_Vencimiento_Pactado IS NULL
            OR Fecha_Vencimiento_Pactado >= Fecha_Ingreso
        ),

    CONSTRAINT CK_Contrato_Termino
        CHECK (
            Fecha_Termino_Efectivo IS NULL
            OR Fecha_Termino_Efectivo >= Fecha_Ingreso
        ),

    -- Coherencia entre término y motivo

    CONSTRAINT CK_Contrato_Motivo
        CHECK (
            (
                Fecha_Termino_Efectivo IS NULL
                AND ID_Motivo_Desvinculacion IS NULL
            )
            OR
            (
                Fecha_Termino_Efectivo IS NOT NULL
                AND ID_Motivo_Desvinculacion IS NOT NULL
            )
        ),

    -- Evitar duplicidad de ingresos

    CONSTRAINT UQ_Colaborador_Fecha_Ingreso
        UNIQUE (ID_Colaborador, Fecha_Ingreso)

);

-- Validacion estructura
EXEC sp_help 'dbo.Contratos';

SELECT
    name AS Nombre_Restriccion,
    definition AS Regla_Validacion
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('dbo.Contratos');

-- Selección de candidatos a recontratación

DROP TABLE IF EXISTS #Candidatos_Reingreso;

SELECT TOP (100)
    ID_Colaborador,
    Codigo_Persona,
    Fecha_Nacimiento,

    DATEADD(YEAR, 18, Fecha_Nacimiento)
        AS Fecha_Minima_Ingreso

INTO #Candidatos_Reingreso

FROM dbo.Colaboradores

WHERE DATEADD(YEAR, 18, Fecha_Nacimiento)
    <= '20240101'

ORDER BY NEWID();


-- Clasificación de grupos contractuales

DROP TABLE IF EXISTS #Grupos_Contractuales;

;WITH Clasificacion AS (

    SELECT
        c.ID_Colaborador,
        c.Codigo_Persona,
        c.Fecha_Nacimiento,

        DATEADD(YEAR, 18, c.Fecha_Nacimiento)
            AS Fecha_Minima_Ingreso,

        CASE
            WHEN r.ID_Colaborador IS NOT NULL THEN 1
            ELSE 0
        END AS Es_Recontratado

    FROM dbo.Colaboradores AS c

    LEFT JOIN #Candidatos_Reingreso AS r
        ON c.ID_Colaborador = r.ID_Colaborador

),
Numeracion AS (

    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY Es_Recontratado
            ORDER BY NEWID()
        ) AS Orden_Grupo

    FROM Clasificacion

)

SELECT
    ID_Colaborador,
    Codigo_Persona,
    Fecha_Nacimiento,
    Fecha_Minima_Ingreso,

    CASE
        WHEN Es_Recontratado = 1
            THEN 'Recontratado'

        WHEN Orden_Grupo <= 400
            THEN 'Activo sin reingreso'

        ELSE 'Inactivo'
    END AS Grupo_Contractual

INTO #Grupos_Contractuales

FROM Numeracion;

-- Validación de la distribución contractual

SELECT
    Grupo_Contractual,
    COUNT(*) AS Total_Colaboradores,
    COUNT(DISTINCT ID_Colaborador) AS Personas_Unicas

FROM #Grupos_Contractuales

GROUP BY Grupo_Contractual;

-- Preparación de colaboradores activos al cierre

DROP TABLE IF EXISTS #Base_Contratos_Activos;

SELECT
    ID_Colaborador,
    Codigo_Persona,
    Fecha_Nacimiento,
    Fecha_Minima_Ingreso,
    Grupo_Contractual,

    ROW_NUMBER() OVER (
        ORDER BY NEWID()
    ) AS Orden_Contrato,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Valor_Fecha

INTO #Base_Contratos_Activos

FROM #Grupos_Contractuales

WHERE Grupo_Contractual IN (
    'Activo sin reingreso',
    'Recontratado'
);

-- Clasificación de contratos vigentes

DROP TABLE IF EXISTS #Tipos_Contratos_Activos;

SELECT
    *,

    CASE
        WHEN Orden_Contrato <= 400 THEN 1
        ELSE 2
    END AS ID_Tipo_Contrato

INTO #Tipos_Contratos_Activos

FROM #Base_Contratos_Activos;

-- Validación de contratos vigentes por modalidad

SELECT
    t.Nombre_Tipo_Contrato,
    COUNT(*) AS Total_Contratos,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS Porcentaje

FROM #Tipos_Contratos_Activos AS c

INNER JOIN dbo.Tipos_Contrato AS t
    ON c.ID_Tipo_Contrato = t.ID_Tipo_Contrato

GROUP BY t.Nombre_Tipo_Contrato

ORDER BY Total_Contratos DESC;

-- Generación de fechas de ingreso propuestas

DROP TABLE IF EXISTS #Fechas_Contratos_Activos;

SELECT
    *,

    CASE
        -- Plazo fijo: temporada de fin de año

        WHEN ID_Tipo_Contrato = 2 THEN
            DATEADD(
                DAY,
                CAST(Valor_Fecha % 61 AS INT),
                CAST('20261101' AS DATE)
            )

        -- Indefinidos recontratados

        WHEN Grupo_Contractual = 'Recontratado' THEN
            DATEADD(
                DAY,
                CAST(Valor_Fecha % 730 AS INT),
                CAST('20250101' AS DATE)
            )

        -- Indefinidos sin reingreso

        ELSE
            DATEADD(
                DAY,
                CAST(
                    Valor_Fecha %
                    (
                        DATEDIFF(
                            DAY,
                            '20150301',
                            '20261231'
                        ) + 1
                    )
                    AS INT
                ),
                CAST('20150301' AS DATE)
            )

    END AS Fecha_Ingreso_Propuesta

INTO #Fechas_Contratos_Activos

FROM #Tipos_Contratos_Activos;

-- Ajuste de fechas según edad mínima

DROP TABLE IF EXISTS #Ingresos_Contratos_Activos;

SELECT
    *,

    CASE
        WHEN Fecha_Ingreso_Propuesta
            < Fecha_Minima_Ingreso

        THEN Fecha_Minima_Ingreso

        ELSE Fecha_Ingreso_Propuesta

    END AS Fecha_Ingreso

INTO #Ingresos_Contratos_Activos

FROM #Fechas_Contratos_Activos;

-- Construcción de contratos vigentes

DROP TABLE IF EXISTS #Contratos_Activos;

SELECT
    ID_Colaborador,
    ID_Tipo_Contrato,
    Fecha_Ingreso,

    CASE
        WHEN ID_Tipo_Contrato = 2 THEN
            DATEADD(
                DAY, -1,
                DATEADD(MONTH, 3, Fecha_Ingreso)
            )
        ELSE NULL
    END AS Fecha_Vencimiento_Pactado,

    CAST(NULL AS DATE)
        AS Fecha_Termino_Efectivo,

    CAST(NULL AS INT)
        AS ID_Motivo_Desvinculacion

INTO #Contratos_Activos

FROM #Ingresos_Contratos_Activos;

-- Visualización de contratos vigentes

SELECT *
FROM #Contratos_Activos
ORDER BY Fecha_Ingreso;

-- Auditoría de contratos vigentes

SELECT
    COUNT(*) AS Total_Contratos,

    COUNT(DISTINCT ID_Colaborador)
        AS Personas_Unicas,

    MIN(Fecha_Ingreso)
        AS Primer_Ingreso,

    MAX(Fecha_Ingreso)
        AS Ultimo_Ingreso,

    SUM(
        CASE
            WHEN ID_Tipo_Contrato = 1 THEN 1
            ELSE 0
        END
    ) AS Indefinidos,

    SUM(
        CASE
            WHEN ID_Tipo_Contrato = 2 THEN 1
            ELSE 0
        END
    ) AS Plazo_Fijo

FROM #Contratos_Activos;

-- Identificar contrataciones posteriores a la fecha actual

SELECT *
FROM #Contratos_Activos
WHERE Fecha_Ingreso > CAST(GETDATE() AS DATE)
ORDER BY Fecha_Ingreso;

-- Validación de edad mínima al contratar

SELECT
    c.Codigo_Persona,
    c.Fecha_Nacimiento,
    a.Fecha_Ingreso
FROM #Contratos_Activos AS a
INNER JOIN dbo.Colaboradores AS c
    ON a.ID_Colaborador = c.ID_Colaborador
WHERE a.Fecha_Ingreso <
    DATEADD(YEAR, 18, c.Fecha_Nacimiento);

    -- Preparación del historial de recontrataciones

DROP TABLE IF EXISTS #Base_Recontrataciones;

SELECT
    a.ID_Colaborador,
    g.Codigo_Persona,
    g.Fecha_Minima_Ingreso,

    a.Fecha_Ingreso AS Fecha_Reingreso,

    DATEADD(
        MONTH, -3, a.Fecha_Ingreso
    ) AS Fecha_Maxima_Termino_Anterior,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Valor_Aleatorio

INTO #Base_Recontrataciones

FROM #Contratos_Activos AS a

INNER JOIN #Grupos_Contractuales AS g
    ON a.ID_Colaborador = g.ID_Colaborador

WHERE g.Grupo_Contractual = 'Recontratado';


SELECT *
FROM #Base_Recontrataciones
ORDER BY Fecha_Reingreso;

-- Validar población de recontratados

SELECT
    COUNT(*) AS Total_Recontratados,
    COUNT(DISTINCT ID_Colaborador) AS Personas_Unicas,
    MIN(Fecha_Reingreso) AS Primer_Reingreso,
    MAX(Fecha_Reingreso) AS Ultimo_Reingreso
FROM #Base_Recontrataciones;

-- Generar posibles fechas de contratación estacional

DROP TABLE IF EXISTS #Temporadas_Contratacion;

SELECT
    DATEFROMPARTS(a.Anio, m.Mes, 1)
        AS Fecha_Ingreso_Candidata,

    m.Temporada

INTO #Temporadas_Contratacion

FROM (
    VALUES (2023), (2024), (2025), (2026)
) AS a(Anio)

CROSS JOIN (
    VALUES
        (1,  N'Verano'),
        (7,  N'Fiestas Patrias'),
        (8,  N'Fiestas Patrias'),
        (10, N'Fin de año'),
        (11, N'Fin de año'),
        (12, N'Verano')
) AS m(Mes, Temporada);

SELECT *
FROM #Temporadas_Contratacion
ORDER BY Fecha_Ingreso_Candidata;

-- Selección de un contrato anterior compatible

DROP TABLE IF EXISTS #Contratos_Reingreso;

SELECT
    r.ID_Colaborador,

    2 AS ID_Tipo_Contrato,

    t.Fecha_Ingreso_Candidata
        AS Fecha_Ingreso,

    t.Fecha_Termino
        AS Fecha_Vencimiento_Pactado,

    t.Fecha_Termino
        AS Fecha_Termino_Efectivo,

    4 AS ID_Motivo_Desvinculacion

INTO #Contratos_Reingreso

FROM #Base_Recontrataciones AS r

CROSS APPLY (

    SELECT TOP (1)
        s.Fecha_Ingreso_Candidata,

        DATEADD(
            DAY, -1,
            DATEADD(
                MONTH, 3,
                s.Fecha_Ingreso_Candidata
            )
        ) AS Fecha_Termino

    FROM #Temporadas_Contratacion AS s

    WHERE s.Fecha_Ingreso_Candidata
        >= r.Fecha_Minima_Ingreso

    AND DATEADD(
        DAY, -1,
        DATEADD(MONTH, 3, s.Fecha_Ingreso_Candidata)
    ) >= '20240101'

    AND DATEADD(
        MONTH, 3,
        DATEADD(
            DAY, -1,
            DATEADD(MONTH, 3, s.Fecha_Ingreso_Candidata)
        )
    ) <= r.Fecha_Reingreso

    ORDER BY NEWID()

) AS t;

-- Consultar contratos históricos de recontratados

SELECT *
FROM #Contratos_Reingreso
ORDER BY Fecha_Ingreso;

-- Validar cantidad de contratos generados

SELECT
    COUNT(*) AS Total_Contratos,
    COUNT(DISTINCT ID_Colaborador) AS Personas_Unicas
FROM #Contratos_Reingreso;

-- Identificar colaboradores sin contrato anterior

SELECT
    r.ID_Colaborador,
    r.Codigo_Persona,
    r.Fecha_Minima_Ingreso,
    r.Fecha_Reingreso
FROM #Base_Recontrataciones AS r

LEFT JOIN #Contratos_Reingreso AS c
    ON r.ID_Colaborador = c.ID_Colaborador

WHERE c.ID_Colaborador IS NULL;

-- Control de calidad DQ-013

SELECT
    c.ID_Colaborador,
    c.Fecha_Ingreso,
    c.Fecha_Termino_Efectivo,
    r.Fecha_Reingreso,

    DATEDIFF(
        DAY,
        c.Fecha_Termino_Efectivo,
        r.Fecha_Reingreso
    ) AS Dias_Entre_Contratos

FROM #Contratos_Reingreso AS c

INNER JOIN #Base_Recontrataciones AS r
    ON c.ID_Colaborador = r.ID_Colaborador

WHERE r.Fecha_Reingreso <
    DATEADD(MONTH, 3, c.Fecha_Termino_Efectivo);

    -- Distribución anual de contratos anteriores

SELECT
    YEAR(Fecha_Termino_Efectivo) AS Anio,
    COUNT(*) AS Total_Desvinculaciones
FROM #Contratos_Reingreso
GROUP BY YEAR(Fecha_Termino_Efectivo)
ORDER BY Anio;

-- Determinar desvinculaciones pendientes por año

;WITH Metas AS (

    SELECT *
    FROM (
        VALUES
            (2024, 70),
            (2025, 110),
            (2026, 170)
    ) AS m(Anio, Meta_Desvinculaciones)

),
Desvinculaciones AS (

    SELECT
        YEAR(Fecha_Termino_Efectivo) AS Anio,
        COUNT(*) AS Bajas_Generadas
    FROM #Contratos_Reingreso
    GROUP BY YEAR(Fecha_Termino_Efectivo)

)

SELECT
    m.Anio,
    m.Meta_Desvinculaciones,

    COALESCE(d.Bajas_Generadas, 0)
        AS Bajas_Generadas,

    m.Meta_Desvinculaciones -
        COALESCE(d.Bajas_Generadas, 0)
        AS Bajas_Pendientes

FROM Metas AS m

LEFT JOIN Desvinculaciones AS d
    ON m.Anio = d.Anio

ORDER BY m.Anio;


-- Preparación de los 250 colaboradores inactivos

DROP TABLE IF EXISTS #Base_Contratos_Inactivos;

SELECT
    ID_Colaborador,
    Codigo_Persona,
    Fecha_Nacimiento,
    Fecha_Minima_Ingreso,

    ROW_NUMBER() OVER (
        ORDER BY Fecha_Minima_Ingreso, NEWID()
    ) AS Orden_Anio,

    ROW_NUMBER() OVER (
        ORDER BY NEWID()
    ) AS Orden_Motivo,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Valor_Fecha,

    ABS(CAST(CHECKSUM(NEWID()) AS BIGINT))
        AS Valor_Duracion

INTO #Base_Contratos_Inactivos

FROM #Grupos_Contractuales

WHERE Grupo_Contractual = 'Inactivo';

-- Clasificación de contratos finalizados

DROP TABLE IF EXISTS #Clasificacion_Inactivos;

SELECT
    *,

    CASE
        WHEN Orden_Anio <= 14 THEN 2024
        WHEN Orden_Anio <= 89 THEN 2025
        ELSE 2026
    END AS Anio_Desvinculacion,

    CASE
        WHEN Orden_Motivo <= 14 THEN 1
        WHEN Orden_Motivo <= 119 THEN 2
        WHEN Orden_Motivo <= 121 THEN 3
        WHEN Orden_Motivo <= 196 THEN 4
        WHEN Orden_Motivo <= 206 THEN 5
        WHEN Orden_Motivo <= 215 THEN 6
        ELSE 7
    END AS ID_Motivo_Desvinculacion

INTO #Clasificacion_Inactivos

FROM #Base_Contratos_Inactivos;

-- Validar bajas pendientes por año

SELECT
    Anio_Desvinculacion,
    COUNT(*) AS Total_Colaboradores
FROM #Clasificacion_Inactivos
GROUP BY Anio_Desvinculacion
ORDER BY Anio_Desvinculacion;

-- Validar distribución de motivos de salida

SELECT
    m.Referencia_Legal,
    m.Nombre_Motivo,
    m.Clasificacion_Salida,
    COUNT(*) AS Total_Desvinculaciones

FROM #Clasificacion_Inactivos AS c

INNER JOIN dbo.Motivos_Desvinculacion AS m
    ON c.ID_Motivo_Desvinculacion =
       m.ID_Motivo_Desvinculacion

GROUP BY
    m.Referencia_Legal,
    m.Nombre_Motivo,
    m.Clasificacion_Salida

ORDER BY Total_Desvinculaciones DESC;

-- Detectar incompatibilidades de edad y año

SELECT
    Codigo_Persona,
    Fecha_Nacimiento,
    Fecha_Minima_Ingreso,
    Anio_Desvinculacion

FROM #Clasificacion_Inactivos

WHERE Fecha_Minima_Ingreso >
    DATEFROMPARTS(Anio_Desvinculacion, 12, 31);

-- Contratos finalizados por vencimiento de plazo fijo

DROP TABLE IF EXISTS #Inactivos_Plazo_Fijo;

SELECT
    c.ID_Colaborador,
    2 AS ID_Tipo_Contrato,

    t.Fecha_Ingreso,

    t.Fecha_Termino
        AS Fecha_Vencimiento_Pactado,

    t.Fecha_Termino
        AS Fecha_Termino_Efectivo,

    c.ID_Motivo_Desvinculacion

INTO #Inactivos_Plazo_Fijo

FROM #Clasificacion_Inactivos AS c

OUTER APPLY (

    SELECT TOP (1)
        s.Fecha_Ingreso_Candidata AS Fecha_Ingreso,

        DATEADD(
            DAY, -1,
            DATEADD(
                MONTH, 3,
                s.Fecha_Ingreso_Candidata
            )
        ) AS Fecha_Termino

    FROM #Temporadas_Contratacion AS s

    WHERE s.Fecha_Ingreso_Candidata
        >= c.Fecha_Minima_Ingreso

    AND YEAR(
        DATEADD(
            DAY, -1,
            DATEADD(
                MONTH, 3,
                s.Fecha_Ingreso_Candidata
            )
        )
    ) = c.Anio_Desvinculacion

    ORDER BY NEWID()

) AS t

WHERE c.ID_Motivo_Desvinculacion = 4;

-- Consultar contratos a plazo fijo generados

SELECT *
FROM #Inactivos_Plazo_Fijo
ORDER BY Fecha_Ingreso;

-- Auditoría de fechas compatibles

SELECT
    COUNT(*) AS Total_Contratos,

    COUNT(Fecha_Ingreso)
        AS Contratos_Con_Fecha,

    COUNT(*) - COUNT(Fecha_Ingreso)
        AS Contratos_Pendientes

FROM #Inactivos_Plazo_Fijo;

SELECT *
FROM #Inactivos_Plazo_Fijo
WHERE Fecha_Ingreso IS NULL;

-- Diagnóstico del contrato sin fechas compatibles

SELECT
    c.ID_Colaborador,
    c.Codigo_Persona,
    p.Nombre,
    p.Apellido,
    c.Fecha_Nacimiento,
    c.Fecha_Minima_Ingreso,
    c.Anio_Desvinculacion,
    c.ID_Motivo_Desvinculacion

FROM #Clasificacion_Inactivos AS c

INNER JOIN dbo.Colaboradores AS p
    ON c.ID_Colaborador = p.ID_Colaborador

INNER JOIN #Inactivos_Plazo_Fijo AS f
    ON c.ID_Colaborador = f.ID_Colaborador

WHERE f.Fecha_Ingreso IS NULL;

-- Corrección del contrato estacional de COL0374

UPDATE #Inactivos_Plazo_Fijo

SET
    Fecha_Ingreso = '20261101',
    Fecha_Vencimiento_Pactado = '20261231',
    Fecha_Termino_Efectivo = '20261231'

WHERE ID_Colaborador = 12
    AND Fecha_Ingreso IS NULL;


-- Validar contrato corregido

SELECT
    *,
    DATEDIFF(
        DAY,
        Fecha_Ingreso,
        Fecha_Termino_Efectivo
    ) + 1 AS Dias_Contrato

FROM #Inactivos_Plazo_Fijo

WHERE ID_Colaborador = 12;

-- Revalidación de contratos a plazo fijo

SELECT
    COUNT(*) AS Total_Contratos,
    COUNT(Fecha_Ingreso) AS Contratos_Con_Fecha,
    COUNT(*) - COUNT(Fecha_Ingreso)
        AS Contratos_Pendientes

FROM #Inactivos_Plazo_Fijo;

-- Determinar límites de fechas para contratos indefinidos

DROP TABLE IF EXISTS #Limites_Indefinidos;

SELECT
    *,

    CASE
        WHEN Fecha_Minima_Ingreso >
            DATEFROMPARTS(Anio_Desvinculacion, 1, 1)
        THEN Fecha_Minima_Ingreso

        ELSE DATEFROMPARTS(
            Anio_Desvinculacion, 1, 1
        )
    END AS Fecha_Minima_Salida,

    DATEFROMPARTS(
        Anio_Desvinculacion, 12, 31
    ) AS Fecha_Maxima_Salida,

    CASE
        WHEN Fecha_Minima_Ingreso > '20150301'
        THEN Fecha_Minima_Ingreso
        ELSE CAST('20150301' AS DATE)
    END AS Limite_Ingreso

INTO #Limites_Indefinidos

FROM #Clasificacion_Inactivos

WHERE ID_Motivo_Desvinculacion <> 4;

-- Generación de fechas de desvinculación

DROP TABLE IF EXISTS #Salidas_Indefinidos;

SELECT
    *,

    DATEADD(
        DAY,
        CAST(
            Valor_Fecha %
            (
                DATEDIFF(
                    DAY,
                    Fecha_Minima_Salida,
                    Fecha_Maxima_Salida
                ) + 1
            ) AS INT
        ),
        Fecha_Minima_Salida
    ) AS Fecha_Termino_Efectivo

INTO #Salidas_Indefinidos

FROM #Limites_Indefinidos;

-- Generación de antigüedad laboral propuesta

DROP TABLE IF EXISTS #Duracion_Indefinidos;

SELECT
    *,

    CASE
        WHEN Valor_Duracion % 100 < 30
            THEN 1 + Valor_Duracion % 90

        WHEN Valor_Duracion % 100 < 65
            THEN 91 + Valor_Duracion % 275

        WHEN Valor_Duracion % 100 < 90
            THEN 366 + Valor_Duracion % 730

        ELSE 1096 + Valor_Duracion % 1825
    END AS Dias_Contrato_Propuestos

INTO #Duracion_Indefinidos

FROM #Salidas_Indefinidos;

-- Generación de contratos indefinidos finalizados

DROP TABLE IF EXISTS #Inactivos_Indefinidos;

SELECT
    ID_Colaborador,

    1 AS ID_Tipo_Contrato,

    CASE
        WHEN DATEADD(
            DAY,
            1 - CAST(Dias_Contrato_Propuestos AS INT),
            Fecha_Termino_Efectivo
        ) < Limite_Ingreso

        THEN Limite_Ingreso

        ELSE DATEADD(
            DAY,
            1 - CAST(Dias_Contrato_Propuestos AS INT),
            Fecha_Termino_Efectivo
        )
    END AS Fecha_Ingreso,

    CAST(NULL AS DATE)
        AS Fecha_Vencimiento_Pactado,

    Fecha_Termino_Efectivo,

    ID_Motivo_Desvinculacion

INTO #Inactivos_Indefinidos

FROM #Duracion_Indefinidos;

-- Consultar contratos indefinidos finalizados

SELECT
    *,
    DATEDIFF(
        DAY,
        Fecha_Ingreso,
        Fecha_Termino_Efectivo
    ) + 1 AS Dias_Contrato

FROM #Inactivos_Indefinidos

ORDER BY Fecha_Ingreso;

-- Auditoría de contratos indefinidos finalizados

SELECT
    COUNT(*) AS Total_Contratos,

    COUNT(DISTINCT ID_Colaborador)
        AS Personas_Unicas,

    COUNT(*) - COUNT(Fecha_Ingreso)
        AS Ingresos_Nulos,

    COUNT(*) - COUNT(Fecha_Termino_Efectivo)
        AS Terminos_Nulos,

    SUM(
        CASE
            WHEN Fecha_Termino_Efectivo < Fecha_Ingreso
            THEN 1
            ELSE 0
        END
    ) AS Fechas_Inconsistentes

FROM #Inactivos_Indefinidos;

-- Consolidación del historial contractual

DROP TABLE IF EXISTS #Contratos_Consolidados;

SELECT *
INTO #Contratos_Consolidados
FROM #Contratos_Activos

UNION ALL

SELECT *
FROM #Contratos_Reingreso

UNION ALL

SELECT *
FROM #Inactivos_Plazo_Fijo

UNION ALL

SELECT *
FROM #Inactivos_Indefinidos;

-- Auditoría de contratos consolidados

SELECT
    COUNT(*) AS Total_Contratos,

    COUNT(DISTINCT ID_Colaborador)
        AS Personas_Unicas,

    SUM(
        CASE
            WHEN Fecha_Termino_Efectivo IS NULL
            THEN 1 ELSE 0
        END
    ) AS Contratos_Vigentes,

    COUNT(Fecha_Termino_Efectivo)
        AS Contratos_Finalizados,

    COUNT(*) - COUNT(Fecha_Ingreso)
        AS Ingresos_Nulos

FROM #Contratos_Consolidados;

-- Distribución histórica de desvinculaciones

SELECT
    YEAR(Fecha_Termino_Efectivo) AS Anio,
    COUNT(*) AS Total_Desvinculaciones

FROM #Contratos_Consolidados

WHERE Fecha_Termino_Efectivo IS NOT NULL

GROUP BY YEAR(Fecha_Termino_Efectivo)

ORDER BY Anio;


-- Cantidad de contratos por colaborador

;WITH Historial AS (

    SELECT
        ID_Colaborador,
        COUNT(*) AS Cantidad_Contratos

    FROM #Contratos_Consolidados

    GROUP BY ID_Colaborador

)

SELECT
    Cantidad_Contratos,
    COUNT(*) AS Total_Colaboradores

FROM Historial

GROUP BY Cantidad_Contratos

ORDER BY Cantidad_Contratos;

-- Detectar inconsistencias contractuales

SELECT
    a.*,
    c.Codigo_Persona,
    c.Fecha_Nacimiento

FROM #Contratos_Consolidados AS a

INNER JOIN dbo.Colaboradores AS c
    ON a.ID_Colaborador = c.ID_Colaborador

WHERE

    -- Edad mínima al ingreso
    a.Fecha_Ingreso <
        DATEADD(YEAR, 18, c.Fecha_Nacimiento)

    OR

    -- Ingreso anterior a la apertura de la empresa
    a.Fecha_Ingreso < '20150301'

    OR

    -- Término anterior al ingreso
    a.Fecha_Termino_Efectivo < a.Fecha_Ingreso

    OR

    -- Indefinido con vencimiento pactado
    (
        a.ID_Tipo_Contrato = 1
        AND a.Fecha_Vencimiento_Pactado IS NOT NULL
    )

    OR

    -- Plazo fijo sin vencimiento pactado
    (
        a.ID_Tipo_Contrato = 2
        AND a.Fecha_Vencimiento_Pactado IS NULL
    )

    OR

    -- Vencimiento de plazo fijo incompatible
    (
        a.ID_Motivo_Desvinculacion = 4
        AND (
            a.ID_Tipo_Contrato <> 2
            OR a.Fecha_Termino_Efectivo IS NULL
            OR a.Fecha_Vencimiento_Pactado IS NULL
            OR a.Fecha_Termino_Efectivo <>
               a.Fecha_Vencimiento_Pactado
        )
    );

    -- DQ-013: intervalo mínimo entre contratos

;WITH Historial AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY ID_Colaborador
            ORDER BY Fecha_Ingreso
        ) AS Numero_Contrato,

        LAG(Fecha_Termino_Efectivo) OVER (
            PARTITION BY ID_Colaborador
            ORDER BY Fecha_Ingreso
        ) AS Termino_Anterior

    FROM #Contratos_Consolidados

)

SELECT *
FROM Historial

WHERE Numero_Contrato > 1

AND (
    Termino_Anterior IS NULL

    OR Fecha_Ingreso <
        DATEADD(MONTH, 3, Termino_Anterior)
);

-- Validación de unicidad contractual

SELECT
    ID_Colaborador,
    Fecha_Ingreso,
    COUNT(*) AS Total_Registros

FROM #Contratos_Consolidados

GROUP BY
    ID_Colaborador,
    Fecha_Ingreso

HAVING COUNT(*) > 1;

-- Carga definitiva del historial contractual

INSERT INTO dbo.Contratos (
    ID_Colaborador,
    ID_Tipo_Contrato,
    Fecha_Ingreso,
    Fecha_Vencimiento_Pactado,
    Fecha_Termino_Efectivo,
    ID_Motivo_Desvinculacion
)
SELECT
    ID_Colaborador,
    ID_Tipo_Contrato,
    Fecha_Ingreso,
    Fecha_Vencimiento_Pactado,
    Fecha_Termino_Efectivo,
    ID_Motivo_Desvinculacion

FROM #Contratos_Consolidados;

-- Inventario de registros permanentes

SELECT 'Regiones' AS Tabla,
    COUNT(*) AS Total_Registros
FROM dbo.Regiones

UNION ALL

SELECT 'Departamentos', COUNT(*)
FROM dbo.Departamentos

UNION ALL

SELECT 'Instalaciones', COUNT(*)
FROM dbo.Instalaciones

UNION ALL

SELECT 'Cargos', COUNT(*)
FROM dbo.Cargos

UNION ALL

SELECT 'Colaboradores', COUNT(*)
FROM dbo.Colaboradores

UNION ALL

SELECT 'Tipos_Contrato', COUNT(*)
FROM dbo.Tipos_Contrato

UNION ALL

SELECT 'Motivos_Desvinculacion', COUNT(*)
FROM dbo.Motivos_Desvinculacion

UNION ALL

SELECT 'Contratos', COUNT(*)
FROM dbo.Contratos;