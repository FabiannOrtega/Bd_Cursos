CREATE DATABASE CURSOS;
GO

USE CURSOS;
GO

-- =============================================
-- CREACIÓN DE TABLAS
-- =============================================

CREATE TABLE PROGRAMA (
    ID_PROGRAMA INT IDENTITY(1,1) PRIMARY KEY, 
    DESCRIPCION VARCHAR(18) NOT NULL
);

CREATE TABLE CURSO (
    ID_CURSO VARCHAR(7) PRIMARY KEY,
    DESCRIPCION VARCHAR(50) NOT NULL,
    COD_PROGRAMA INT NOT NULL,
    FOREIGN KEY (COD_PROGRAMA) REFERENCES PROGRAMA(ID_PROGRAMA)
);

CREATE TABLE REQUISITO (
    COD_CURSO VARCHAR(7) NOT NULL,
    COD_REQUISITO VARCHAR(7) NOT NULL,
    PRIMARY KEY (COD_CURSO, COD_REQUISITO),
    FOREIGN KEY (COD_CURSO) REFERENCES CURSO(ID_CURSO),
    FOREIGN KEY (COD_REQUISITO) REFERENCES CURSO(ID_CURSO)
);

CREATE TABLE ESTUDIANTE (
    ID_ESTUD INT PRIMARY KEY NOT NULL,
    NOMBRE VARCHAR(10) NOT NULL,
    APELLIDO VARCHAR(20) NOT NULL
);

CREATE TABLE ESTUDxPROG (
    COD_ESTUD INT NOT NULL,
    COD_PROG INT NOT NULL,
    PRIMARY KEY (COD_ESTUD, COD_PROG),
    FOREIGN KEY (COD_ESTUD) REFERENCES ESTUDIANTE(ID_ESTUD),
    FOREIGN KEY (COD_PROG) REFERENCES PROGRAMA(ID_PROGRAMA)
);

CREATE TABLE PROFESOR (
    ID_PROF INT PRIMARY KEY NOT NULL,
    NOMBRE VARCHAR(10) NOT NULL,
    APELLIDO VARCHAR(20) NOT NULL
);

CREATE TABLE MATRICULA (
    COD_ESTUD INT NOT NULL,
    COD_CURSO VARCHAR(7) NOT NULL,
    COD_PROF INT NOT NULL,
    PERIODO VARCHAR(10) NOT NULL,
    ANIO INT NOT NULL,
    NOTA DECIMAL(3, 1) NOT NULL, 
    PRIMARY KEY (COD_ESTUD, COD_CURSO, PERIODO, ANIO),
    FOREIGN KEY (COD_ESTUD) REFERENCES ESTUDIANTE(ID_ESTUD),
    FOREIGN KEY (COD_CURSO) REFERENCES CURSO(ID_CURSO),
    FOREIGN KEY (COD_PROF) REFERENCES PROFESOR(ID_PROF)
);
GO

-- =============================================
-- PROCEDIMIENTOS ALMACENADOS
-- =============================================

CREATE PROCEDURE MatriculaSP 
(
    @COD_ESTUD INT,
    @COD_CURSO VARCHAR(7),
    @COD_PROF  INT,
    @PERIODO   VARCHAR(10),
    @ANIO      INT
)
AS
BEGIN
    DECLARE @NumeroEstudiantes INT;
    DECLARE @COD_PROG INT;

    SELECT @NumeroEstudiantes = COUNT(*)
    FROM MATRICULA
    WHERE COD_CURSO = @COD_CURSO AND ANIO = @ANIO AND PERIODO = @PERIODO;

    IF @NumeroEstudiantes < 10
    BEGIN
        SELECT @COD_PROG = COD_PROGRAMA
        FROM CURSO
        WHERE ID_CURSO = @COD_CURSO;
        
        INSERT INTO MATRICULA (COD_ESTUD, COD_CURSO, COD_PROF, PERIODO, ANIO, NOTA)
        VALUES (@COD_ESTUD, @COD_CURSO, @COD_PROF, @PERIODO, @ANIO, 0.0);
    END
    ELSE
    BEGIN
        PRINT 'El curso ya tiene el máximo de estudiantes matriculados.';
    END
END;
GO

CREATE PROCEDURE RetiroSP 
(
    @COD_ESTUD INT,
    @COD_CURSO VARCHAR(7),
    @PERIODO VARCHAR(10),
    @ANIO INT
)
AS
BEGIN
    DECLARE @NotaEstudiante FLOAT;

    SELECT @NotaEstudiante = NOTA
    FROM MATRICULA
    WHERE COD_ESTUD = @COD_ESTUD 
      AND COD_CURSO = @COD_CURSO
      AND PERIODO = @PERIODO
      AND ANIO = @ANIO;

    IF @NotaEstudiante < 7.0
    BEGIN
        DELETE FROM MATRICULA
        WHERE COD_ESTUD = @COD_ESTUD
          AND COD_CURSO = @COD_CURSO
          AND PERIODO = @PERIODO
          AND ANIO = @ANIO;
        
        PRINT 'Matrícula retirada con éxito.';
    END
    ELSE
    BEGIN
        PRINT 'No se puede retirar la matrícula. La nota no es válida para el retiro.';
    END
END;
GO

-- =============================================
-- VISTAS
-- =============================================

CREATE VIEW DetalleCursosMatriculados AS
SELECT
    E.NOMBRE AS NombreEstudiante,         
    E.APELLIDO AS ApellidoEstudiante,     
    C.DESCRIPCION AS NombreCurso,         
    P.NOMBRE AS NombreDocente,        
    M.PERIODO,                          
    M.ANIO                                
FROM
    MATRICULA M
JOIN
    ESTUDIANTE E ON M.COD_ESTUD = E.ID_ESTUD 
JOIN 
    CURSO C ON M.COD_CURSO = C.ID_CURSO     
JOIN 
    PROFESOR P ON M.COD_PROF = P.ID_PROF   
WHERE 
    M.PERIODO = 'III ETAPA'              
    AND M.ANIO = 2024;    
GO

CREATE VIEW CursosPerdidos AS
SELECT 
    E.NOMBRE AS NombreEstudiante,         
    E.APELLIDO AS ApellidoEstudiante,     
    C.DESCRIPCION AS NombreCurso,         
    M.PERIODO,                            
    M.ANIO,                               
    M.NOTA                                
FROM
    MATRICULA M
JOIN
    ESTUDIANTE E ON M.COD_ESTUD = E.ID_ESTUD  
JOIN 
    CURSO C ON M.COD_CURSO = C.ID_CURSO       
WHERE 
    M.NOTA > 0.1 AND M.NOTA < 7.0                            
    AND NOT EXISTS (                       
        SELECT 1
        FROM MATRICULA M2
        WHERE M2.COD_ESTUD = M.COD_ESTUD
          AND M2.COD_CURSO = M.COD_CURSO
          AND M2.ANIO > M.ANIO
    );
GO

-- =============================================
-- TRIGGERS
-- =============================================

CREATE TRIGGER NoPermite3Cursos
ON MATRICULA
INSTEAD OF INSERT
AS
BEGIN
    DECLARE @COD_ESTUD INT, @COD_CURSO VARCHAR(7), @PERIODO VARCHAR(10), @ANIO INT;

    SELECT @COD_ESTUD = COD_ESTUD, @COD_CURSO = COD_CURSO, @PERIODO = PERIODO, @ANIO = ANIO
    FROM INSERTED;

    DECLARE @CursosAprobados INT;
    SELECT @CursosAprobados = COUNT(*)
    FROM MATRICULA
    WHERE COD_ESTUD = @COD_ESTUD
      AND NOT EXISTS (
          SELECT 1
          FROM MATRICULA m
          WHERE m.COD_ESTUD = @COD_ESTUD
            AND m.NOTA >= 7.0
      );

    IF (@CursosAprobados < 6)
    BEGIN
        DECLARE @CursosInscritos INT;
        SELECT @CursosInscritos = COUNT(*)
        FROM MATRICULA
        WHERE COD_ESTUD = @COD_ESTUD
          AND PERIODO = @PERIODO
          AND ANIO = @ANIO;

        IF (@CursosInscritos >= 2)
        BEGIN
            RAISERROR('No se pueden inscribir más de 2 cursos sin haber aprobado al menos 6 cursos previamente.', 16, 1);
            RETURN;
        END
    END

    INSERT INTO MATRICULA (COD_ESTUD, COD_CURSO, COD_PROF, PERIODO, ANIO, NOTA)
    SELECT COD_ESTUD, COD_CURSO, COD_PROF, PERIODO, ANIO, NOTA
    FROM INSERTED;
END;
GO

CREATE TRIGGER NoPermiteAdelantos
ON MATRICULA
AFTER INSERT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM INSERTED)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM INSERTED I
            JOIN REQUISITO R ON R.COD_CURSO = I.COD_CURSO
            LEFT JOIN MATRICULA M ON M.COD_ESTUD = I.COD_ESTUD AND M.COD_CURSO = R.COD_REQUISITO
            WHERE (M.NOTA IS NULL OR M.NOTA < 7.0)
        )
        BEGIN
            RAISERROR('El estudiante no ha aprobado el curso requisito. No se puede matricular en este curso.', 16, 1);
            ROLLBACK TRANSACTION;
        END
    END
END;
GO

CREATE TRIGGER AsignarNotaAutomatica
ON MATRICULA
AFTER INSERT
AS
BEGIN
    DECLARE @COD_ESTUD INT;
    DECLARE @COD_CURSO VARCHAR(7);
    DECLARE @PERIODO VARCHAR(10);
    DECLARE @ANIO INT;

    SELECT @COD_ESTUD = COD_ESTUD, @COD_CURSO = COD_CURSO, @PERIODO = PERIODO, @ANIO = ANIO FROM INSERTED;

    UPDATE MATRICULA
    SET NOTA = 0.0
    WHERE COD_ESTUD = @COD_ESTUD AND COD_CURSO = @COD_CURSO AND PERIODO = @PERIODO AND ANIO = @ANIO;
END;
GO

-- =============================================
-- CONSULTAS SELECT DE REPORTES
-- =============================================

-- 1. ¿Cuántos cursos ganados tiene cada estudiante (por programa)?
SELECT 
    M.COD_ESTUD,
    E.NOMBRE,
    E.APELLIDO,
    P.DESCRIPCION AS Programa,
    COUNT(C.ID_CURSO) AS CursosGanados
FROM
    MATRICULA AS M
INNER JOIN
    ESTUDIANTE AS E ON M.COD_ESTUD = E.ID_ESTUD
INNER JOIN 
    CURSO AS C ON C.ID_CURSO = M.COD_CURSO
INNER JOIN
    PROGRAMA AS P ON P.ID_PROGRAMA = C.COD_PROGRAMA
WHERE 
    M.NOTA >= 7.0
GROUP BY 
    M.COD_ESTUD, E.NOMBRE, E.APELLIDO, P.DESCRIPCION;

-- 2. Cursos candidatos para cerrarse (estudiantes matriculados < 3)
SELECT 
    C.ID_CURSO, 
    C.DESCRIPCION AS NombreCurso, 
    COUNT(M.COD_ESTUD) AS EstudiantesMatriculados
FROM 
    CURSO C
LEFT JOIN 
    MATRICULA M ON C.ID_CURSO = M.COD_CURSO
WHERE 
    M.PERIODO = 'III ETAPA'
    AND M.ANIO = YEAR(GETDATE())
GROUP BY 
    C.ID_CURSO, C.DESCRIPCION
HAVING 
    COUNT(M.COD_ESTUD) < 3;

-- 3. Estudiantes que han ganado todos los cursos de algún programa
SELECT
    E.NOMBRE AS NombreEstudiante,
    E.APELLIDO AS ApellidoEstudiante,
    P.DESCRIPCION AS Programa
FROM 
    ESTUDIANTE E
JOIN 
    ESTUDxPROG EP ON E.ID_ESTUD = EP.COD_ESTUD
JOIN 
    PROGRAMA P ON EP.COD_PROG = P.ID_PROGRAMA
JOIN 
    CURSO C ON C.COD_PROGRAMA = P.ID_PROGRAMA
JOIN 
    MATRICULA M ON M.COD_ESTUD = E.ID_ESTUD AND M.COD_CURSO = C.ID_CURSO
WHERE 
    M.NOTA >= 7.0
GROUP BY 
    E.ID_ESTUD, P.ID_PROGRAMA, E.NOMBRE, E.APELLIDO, P.DESCRIPCION
HAVING 
    COUNT(C.ID_CURSO) = 
    (SELECT COUNT(*) 
     FROM CURSO C2 
     WHERE C2.COD_PROGRAMA = P.ID_PROGRAMA);

-- 4. Programa con más estudiantes actualmente
SELECT 
    P.DESCRIPCION AS Programa,
    COUNT(E.ID_ESTUD) AS TotalEstudiantes
FROM 
    PROGRAMA P
JOIN 
    ESTUDxPROG EP ON P.ID_PROGRAMA = EP.COD_PROG
JOIN 
    ESTUDIANTE E ON EP.COD_ESTUD = E.ID_ESTUD
GROUP BY 
    P.DESCRIPCION
ORDER BY 
    TotalEstudiantes DESC;

-- 5. Estudiantes que no se han matriculado este periodo
SELECT  
    E.ID_ESTUD AS IdEstudiante,
    E.NOMBRE AS NombreEstudiante,
    E.APELLIDO AS ApellidoEstudiante
FROM 
    ESTUDIANTE E
WHERE 
    E.ID_ESTUD NOT IN (
        SELECT COD_ESTUD
        FROM MATRICULA
        WHERE PERIODO = 'III ETAPA' AND ANIO = 2024
    );

-- 6. Estudiantes del programa de Informática que llevan Inglés simultáneamente
SELECT
    E.NOMBRE AS NombreEstudiante,
    E.APELLIDO AS ApellidoEstudiante
FROM
    ESTUDIANTE E
JOIN 
    ESTUDxPROG EP1 ON E.ID_ESTUD = EP1.COD_ESTUD
JOIN 
    PROGRAMA P1 ON EP1.COD_PROG = P1.ID_PROGRAMA
JOIN 
    ESTUDxPROG EP2 ON E.ID_ESTUD = EP2.COD_ESTUD
JOIN
    PROGRAMA P2 ON EP2.COD_PROG = P2.ID_PROGRAMA
WHERE
    P1.DESCRIPCION = 'INFORMATICA'
    AND P2.DESCRIPCION = 'INGLES';
