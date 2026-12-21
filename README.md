# BD_CURSOS
Base de datos en **T-SQL** para gestionar programas, cursos, prerrequisitos, estudiantes, profesores y matrículas.

## Contenido del script
- **Tablas:** `PROGRAMA`, `CURSO`, `REQUISITO`, `ESTUDIANTE`, `ESTUDxPROG`, `PROFESOR`, `MATRICULA`.
- **Procedimientos:** `MatriculaSP` (cupo máximo de 10) y `RetiroSP` (retiro solo si `NOTA < 7.0`).
- **Vistas:** `DetalleCursosMatriculados` y `CursosPerdidos`.
- **Triggers:** `NoPermite3Cursos`, `NoPermiteAdelantos` y `AsignarNotaAutomatica`.
- **Reportes:** 6 consultas `SELECT` para aprobados, cierre de cursos, programas completos, matrícula y cruces de programas.

## Uso
1. Clona el repo y abre el `.sql` en **SQL Server Management Studio** o **Azure Data Studio**.
2. Ejecuta el script completo y carga datos base para probar.
