# Workforce Analytics | People Analytics

**SQL Server · Power BI · DAX · Data Quality · Business Intelligence**

## 📌 Resumen ejecutivo

¿Puede una organización aumentar su dotación y, al mismo tiempo, enfrentar mayores desafíos en la retención del talento?

Workforce Analytics es un proyecto integral de People Analytics orientado al análisis de la evolución de la dotación, la composición laboral y la rotación de una empresa ficticia del sector retail y servicios en Chile, durante el periodo 2024–2026.

La solución fue desarrollada desde cero, integrando el diseño de una base de datos relacional en SQL Server, la simulación de escenarios empresariales, controles de calidad y un dashboard ejecutivo en Power BI.

### Alcance del proyecto

| Indicador | Resultado |
|---|---:|
| Tablas relacionales | 18 |
| Registros en la base de datos | 713.878 |
| Colaboradores sintéticos | 750 |
| Contratos laborales | 850 |
| Turnos programados | 699.012 |
| Reglas de negocio numeradas | 125 |
| Registros en la vista analítica Workforce | 26.388 |
| Periodo de análisis | 2024–2026 |

> Los datos son 100 % sintéticos. Los resultados representan un escenario empresarial simulado y no corresponden a información real de trabajadores ni a estadísticas del mercado laboral.

---

## 📊 Vista general del dashboard

![Workforce Overview](03_Dashboard/Workforce%20Overview.png)

**[Consultar el dashboard completo en PDF](03_Dashboard/Workforce%20Analytics.pdf)**

**[Explorar las consultas SQL del proyecto](02_SQL_Analysis/07_Workforce_Analytics.sql)**

**[Consultar las reglas de negocio y el diccionario de datos](04_Documentation/PeopleAnalytics_Reglas_Negocio.pdf)**

---

## 🎯 Objetivo de negocio

Desarrollar una solución de inteligencia de negocios que permita transformar datos de Recursos Humanos en indicadores útiles para la gestión estratégica de personas.

El proyecto busca responder las siguientes preguntas:

- ¿Cómo ha evolucionado la dotación de la organización?
- ¿El crecimiento de la fuerza laboral está acompañado de una mayor rotación?
- ¿Cómo se distribuyen los colaboradores según edad, antigüedad, jornada y estructura organizacional?
- ¿Cuáles son los principales motivos de desvinculación?
- ¿Qué departamentos e instalaciones requieren mayor atención en materia de retención?

---

## 🔎 Principales hallazgos

### 1. Crecimiento sostenido de la dotación

La dotación pasó de 275 colaboradores al inicio de 2024 a 500 al cierre de 2026, registrando un crecimiento acumulado del **81,82 %**.

Durante 2026 se contabilizaron 266 contrataciones y 170 desvinculaciones, generando un saldo contractual positivo de 96.

### 2. Incremento de la rotación laboral

| Indicador | 2024 | 2025 | 2026 |
|---|---:|---:|---:|
| Dotación inicial | 275 | 333 | 404 |
| Contrataciones | 128 | 181 | 266 |
| Desvinculaciones | 70 | 110 | 170 |
| Dotación final | 333 | 404 | 500 |
| Crecimiento anual | 21,09 % | 21,32 % | 23,76 % |
| Rotación anual | 24,40 % | 30,66 % | 40,93 % |
| Renuncias voluntarias | 7 | 24 | 74 |
| Rotación voluntaria | 2,44 % | 6,69 % | 17,82 % |

La rotación anual aumentó 16,53 puntos porcentuales entre 2024 y 2026.

Este comportamiento refleja un escenario en el que la expansión organizacional coexiste con mayores niveles de rotación.

### 3. Mayor participación de las renuncias voluntarias

En 2026, las renuncias voluntarias representaron el 43,53 % de las desvinculaciones, convirtiéndose en el principal motivo de salida.

Su participación aumentó desde un 10,00 % en 2024 hasta un 43,53 % en 2026.

Este resultado permite identificar una oportunidad de análisis en las estrategias de retención del talento.

### 4. Caracterización de la fuerza laboral

Al cierre de 2026:

- El 64 % de los colaboradores tiene entre 18 y 35 años.
- El 35,6 % presenta una antigüedad inferior a un año.
- El 30,2 % cuenta con cinco años o más de antigüedad.
- El 80 % mantiene un contrato indefinido.
- El 76 % trabaja bajo modalidad Full Time.
- El 58,4 % ocupa cargos operativos.
- La Región Metropolitana concentra el 49,2 % de la dotación.

---

## 💡 Recomendaciones de negocio

A partir de los resultados del escenario simulado, se proponen las siguientes líneas de acción:

- Fortalecer el seguimiento de las renuncias voluntarias mediante entrevistas de salida y análisis segmentado.
- Evaluar estrategias de incorporación, adaptación y retención durante el primer año laboral.
- Monitorear la rotación por departamento e instalación, considerando conjuntamente la cantidad de salidas y la dotación promedio.
- Integrar los indicadores de contratación y desvinculación en la planificación de la fuerza laboral.
- Complementar el análisis con indicadores de absentismo, clima laboral y compensaciones.

Las recomendaciones constituyen hipótesis y oportunidades de análisis. Los indicadores disponibles no permiten establecer relaciones causales sobre los motivos de salida.

---

## 🏗️ Arquitectura de la solución

El proyecto fue desarrollado mediante un flujo integral de datos, desde la construcción de la fuente hasta la visualización ejecutiva.

```mermaid
flowchart LR
    A[Reglas de negocio] --> B[Base de datos SQL Server]
    B --> C[Simulación de datos]
    C --> D[Validación y calidad]
    D --> E[Vistas analíticas SQL]
    E --> F[Power Query]
    F --> G[Modelo de datos y DAX]
    G --> H[Dashboard Power BI]
```

### Modelado relacional

La base de datos contempla las principales entidades de una organización:

- Colaboradores y contratos.
- Historial laboral y movimientos internos.
- Regiones, instalaciones, departamentos y cargos.
- Jornadas, calendarios y programación de turnos.
- Vacaciones, absentismos y permisos.
- Catálogos de tipos de contrato y causales de desvinculación.

La estructura relacional permite mantener la trazabilidad histórica de los colaboradores y desarrollar distintos proyectos analíticos sobre una misma fuente de información.

### Preparación del modelo analítico

Se desarrollaron dos vistas principales para su integración con Power BI:

| Vista | Propósito |
|---|---|
| `vw_Workforce_Analytics` | Consolidación mensual de apertura, cierre, altas y bajas, enriquecida con atributos laborales y organizacionales |
| `vw_Workforce_Meses` | Dimensión temporal mensual para el análisis de los 36 meses del periodo 2024–2026 |

En Power BI se estableció una relación de uno a varios entre la dimensión mensual y la vista Workforce, utilizando el campo `Fecha_Mes`.

---

## 🛠️ Metodología y competencias técnicas

### SQL Server

- Diseño de bases de datos relacionales.
- Creación de tablas y catálogos.
- Claves primarias y foráneas.
- Restricciones de integridad mediante `CHECK` y `UNIQUE`.
- Generación controlada de datos sintéticos.
- CTE, subconsultas y funciones de ventana.
- Tablas temporales y funciones de fecha.
- Reconstrucción de vigencias históricas.
- Transacciones y manejo de excepciones.
- Vistas, funciones y procedimientos almacenados.

### Data Quality

Se incorporaron controles preventivos y controles posteriores a la generación de datos para identificar:

- Registros duplicados e inconsistencias de identificación.
- Incoherencias de fechas y vigencias contractuales.
- Superposiciones y discontinuidades en el historial laboral.
- Inconsistencias entre contratos y motivos de desvinculación.
- Ausencia de cobertura histórica.
- Diferencias entre las dotaciones de apertura y cierre.

También se realizaron verificaciones de restricciones e integridad mediante `DBCC CHECKCONSTRAINTS` y `DBCC CHECKDB`.

Los controles principales del análisis Workforce no reportaron incidencias en la muestra generada.

Se validó la siguiente identidad mensual durante los 36 meses analizados:

**Dotación inicial + Contrataciones − Desvinculaciones = Dotación final**

### Power BI y DAX

- Conexión directa a SQL Server mediante Power Query.
- Verificación de tipos de datos.
- Modelado relacional.
- Medidas DAX y manejo del contexto de filtro.
- Comparativos mensuales (MoM) e interanuales (YoY).
- Indicadores de variación en puntos porcentuales.
- Segmentación dinámica.
- Formato condicional.
- Tooltips personalizados.
- Narrativas dinámicas mediante medidas DAX.

---

## 📈 Visualización de resultados

El informe está compuesto por tres páginas que permiten avanzar desde una perspectiva ejecutiva hasta un análisis detallado de la fuerza laboral.

### 1. Workforce Overview

Resumen ejecutivo de gestión de personas.

Indicadores principales:

- Dotación activa.
- Contrataciones y desvinculaciones.
- Rotación anual.
- Crecimiento de dotación.
- Variaciones mensuales e interanuales.
- Distribución geográfica.

![Workforce Overview](03_Dashboard/Workforce%20Overview.png)

### 2. Workforce Profile

Composición y caracterización de la fuerza laboral.

Indicadores principales:

- Edad y antigüedad promedio.
- Jornada semanal promedio.
- Composición por sexo.
- Distribución por rango etario.
- Tipo de contrato y modalidad de jornada.
- Estructura organizacional.

![Workforce Profile](03_Dashboard/Workforce%20Profile.png)

### 3. Turnover Analytics

Análisis de rotación, desvinculaciones y retención del talento.

Indicadores principales:

- Rotación total y voluntaria.
- Evolución mensual y comparación interanual.
- Principales motivos de desvinculación.
- Clasificación de las salidas.
- Rotación por departamento e instalación.
- Formato condicional basado en la tasa general del periodo.

![Turnover Analytics](03_Dashboard/Turnover%20Analytics.png)

---

## 📐 Definición de indicadores

| Indicador | Metodología |
|---|---|
| Dotación inicial | Colaboradores activos al inicio del periodo |
| Dotación final | Colaboradores activos al cierre del periodo |
| Contrataciones | Contratos iniciados durante el periodo |
| Desvinculaciones | Contratos finalizados durante el periodo |
| Dotación promedio | Promedio de las dotaciones mensuales de apertura y cierre |
| Tasa de rotación | Desvinculaciones / Dotación promedio |
| Rotación voluntaria | Renuncias voluntarias / Dotación promedio |
| Peso de renuncias voluntarias | Renuncias voluntarias / Total de desvinculaciones |
| Crecimiento de dotación | (Dotación final − Dotación inicial) / Dotación inicial |
| Variación MoM | Variación respecto al mes anterior |
| Variación YoY | Variación respecto al periodo equivalente del año anterior |

Los contratos cuyo término efectivo coincide con la fecha de cierre se consideran finalizados en dicho corte.

Las tasas de rotación pueden superar el 100 % en determinadas unidades organizacionales, especialmente cuando existe una dotación promedio reducida. Por ello, se recomienda analizar conjuntamente la tasa, la población de referencia y el número de desvinculaciones.

---

## 📁 Estructura del repositorio

| Carpeta | Contenido |
|---|---|
| [01_Database](01_Database/) | Scripts de construcción de la base de datos, simulación y validaciones |
| [02_SQL_Analysis](02_SQL_Analysis/) | Consultas analíticas y vistas de Workforce Analytics |
| [03_Dashboard](03_Dashboard/) | Capturas y versión PDF del informe Power BI |
| [04_Documentation](04_Documentation/) | Reglas de negocio, diccionario de datos y trazabilidad |

### Cómo consultar el proyecto

- Visualizar las tres páginas del dashboard desde este README.
- Descargar el [informe completo en PDF](03_Dashboard/Workforce%20Analytics.pdf).
- Revisar el [script analítico SQL](02_SQL_Analysis/07_Workforce_Analytics.sql).
- Consultar la [documentación de reglas de negocio](04_Documentation/PeopleAnalytics_Reglas_Negocio.pdf).

Los scripts de construcción se conservan como evidencia del proceso iterativo de desarrollo. Están organizados por etapas y pueden contener consultas exploratorias, validaciones y objetos temporales que requieren ejecución secuencial.

No constituyen todavía un instalador automatizado cuya ejecución completa desde una base vacía haya sido verificada.

---

## 🚀 Limitaciones y próximos pasos

- Los datos y resultados corresponden a una empresa ficticia.
- Las distribuciones simuladas responden a supuestos de negocio definidos para el proyecto.
- No se pretende representar estadísticas reales del sector retail ni determinar causalidad.
- Las comparaciones interanuales de 2024 no están disponibles, dado que el periodo analítico comienza en ese año.
- Las referencias a normativa laboral requieren validación especializada antes de cualquier implementación real.
- El dashboard se presenta actualmente mediante capturas y PDF.
- Se contempla incorporar una versión interactiva en Tableau Public.
- La base de datos permitirá desarrollar un segundo proyecto enfocado en absentismo, asistencia y planificación laboral.

---

## 👩‍💻 Sobre la autora

**Dayana Rodríguez | People Analytics · HR Data Analyst**

Licenciada en Relaciones Industriales, con experiencia profesional en remuneraciones, gestión de información de personas, validación de datos, reportería y procesos de nómina de alto volumen.

Desarrollo soluciones que integran mi conocimiento de Recursos Humanos con herramientas de análisis de datos, automatización e inteligencia de negocios, orientadas a la calidad de la información y la toma de decisiones.

**Herramientas:** SQL Server · PostgreSQL · Python · Power BI · Tableau · Excel

- [LinkedIn](https://www.linkedin.com/in/dayanarodriguezdatapeopleanalyst/)
- [GitHub](https://github.com/DayaRodriguezM)

---

*Proyecto de portafolio profesional | People Analytics | Diciembre 2026*
