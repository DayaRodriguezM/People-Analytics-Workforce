-- Proyecto: People Analytics
-- Objetivo: Análisis integral de gestión de personas
-- Autora: Dayana Rodríguez
-- Fuente: Datos 100% sintéticos

USE master;
GO

-- Creación de la base de datos
CREATE DATABASE PeopleAnalytics;
GO

-- Selección de la base de datos
USE PeopleAnalytics;
GO

-- Validación de la base de datos activa
SELECT DB_NAME() AS BaseDatosActual;

-- Creación de la tabla Regiones
CREATE TABLE Regiones (
    ID_Region INT IDENTITY(1,1) PRIMARY KEY,
    Nombre_Region NVARCHAR(100) NOT NULL UNIQUE,
    Zona_Geografica NVARCHAR(20) NOT NULL,

    CONSTRAINT CK_Zona_Geografica
        CHECK (Zona_Geografica IN ('Norte', 'Centro', 'Sur'))
);
GO

-- Creación de la tabla Departamentos
CREATE TABLE Departamentos (
    ID_Departamento INT IDENTITY(1,1) PRIMARY KEY,
    Nombre_Departamento NVARCHAR(100) NOT NULL UNIQUE,
    Descripcion NVARCHAR(250)
);
GO

-- Creación de la tabla Instalaciones
CREATE TABLE Instalaciones (
    ID_Instalacion INT IDENTITY(1,1) PRIMARY KEY,
    ID_Region INT NOT NULL,
    Nombre_Instalacion NVARCHAR(100) NOT NULL UNIQUE,
    Ciudad NVARCHAR(100) NOT NULL,
    Tipo_Instalacion NVARCHAR(50) NOT NULL,
    Fecha_Apertura DATE NOT NULL,
    Estado BIT NOT NULL DEFAULT 1,

    CONSTRAINT FK_Instalaciones_Regiones
        FOREIGN KEY (ID_Region)
        REFERENCES Regiones(ID_Region),

    CONSTRAINT CK_Tipo_Instalacion
        CHECK (Tipo_Instalacion IN (
            'Sucursal',
            'Oficina Central',
            'Centro de Distribución'
        ))
);
GO

-- Creación de la tabla Cargos
CREATE TABLE Cargos (
    ID_Cargo INT IDENTITY(1,1) PRIMARY KEY,
    ID_Departamento INT NOT NULL,
    Nombre_Cargo NVARCHAR(100) NOT NULL,
    Nivel_Cargo NVARCHAR(50) NOT NULL,
    Estado BIT NOT NULL DEFAULT 1,

    CONSTRAINT FK_Cargos_Departamentos
        FOREIGN KEY (ID_Departamento)
        REFERENCES Departamentos(ID_Departamento),

    CONSTRAINT UQ_Cargo_Departamento
        UNIQUE (ID_Departamento, Nombre_Cargo),

    CONSTRAINT CK_Nivel_Cargo
        CHECK (Nivel_Cargo IN (
            'Operativo',
            'Administrativo',
            'Profesional',
            'Supervisión',
            'Jefatura',
            'Gerencia'
        ))
);
GO

-- Creación de la tabla Colaboradores
CREATE TABLE Colaboradores (
    ID_Colaborador INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(60) NOT NULL,
    Apellido NVARCHAR(60) NOT NULL,
    Fecha_Nacimiento DATE NOT NULL,
    Genero NVARCHAR(30) NOT NULL,

    CONSTRAINT CK_Genero
        CHECK (Genero IN (
            'Femenino',
            'Masculino',
            'No binario',
            'No informado'
        ))
);
GO

-- Consultar las tablas creadas en PeopleAnalytics
SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

-- Inserción de registros en la tabla Regiones

INSERT INTO Regiones (Nombre_Region, Zona_Geografica)
VALUES
    (N'Arica y Parinacota', N'Norte'),
    (N'Tarapacá', N'Norte'),
    (N'Antofagasta', N'Norte'),
    (N'Atacama', N'Norte'),
    (N'Coquimbo', N'Norte'),
    (N'Valparaíso', N'Centro'),
    (N'Metropolitana', N'Centro'),
    (N'O’Higgins', N'Centro'),
    (N'Maule', N'Centro'),
    (N'Ñuble', N'Sur'),
    (N'Biobío', N'Sur'),
    (N'La Araucanía', N'Sur'),
    (N'Los Ríos', N'Sur'),
    (N'Los Lagos', N'Sur'),
    (N'Aysén', N'Sur'),
    (N'Magallanes', N'Sur');
GO

-- Inserción de registros en la tabla Departamentos

INSERT INTO Departamentos
    (Nombre_Departamento, Descripcion)
VALUES
    (N'Operaciones',
     N'Gestión de instalaciones y continuidad operativa'),

    (N'Comercial',
     N'Gestión de ventas y estrategia comercial'),

    (N'Logística',
     N'Distribución, almacenamiento e inventarios'),

    (N'Recursos Humanos',
     N'Gestión de personas, remuneraciones y talento'),

    (N'Finanzas',
     N'Contabilidad, presupuestos y control financiero'),

    (N'Tecnología',
     N'Sistemas, soporte tecnológico y transformación digital'),

    (N'Administración',
     N'Gestión administrativa y servicios internos'),

    (N'Mantenimiento',
     N'Mantenimiento preventivo y correctivo de instalaciones');
GO

-- Visualización de los registros

SELECT * FROM Regiones;

SELECT * FROM Departamentos;

-- Conteo de registros por tabla

SELECT
    'Regiones' AS Tabla,
    COUNT(*) AS Total_Registros
FROM Regiones

UNION ALL

SELECT
    'Departamentos' AS Tabla,
    COUNT(*) AS Total_Registros
FROM Departamentos;