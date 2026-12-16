# AgendaTurnos — Portal de solicitud de horas médicas con CI/CD

Aplicación web estática (HTML, CSS) servida con **Nginx** dentro de **Docker**. Es un portal de demostración para consultar especialidades, horarios simulados y un formulario de solicitud de hora que valida los campos en el navegador (sin enviar datos a ningún servidor). No requiere API, base de datos ni infraestructura en la nube.

## Estructura

```
src/                  contenido del sitio (index.html, verificacion.html, styles.css)
tests/                pruebas de contenido (unittest)
Dockerfile            imagen basada en nginx:alpine con HEALTHCHECK
docker-compose.yml    servicio local en el puerto 8080
.github/workflows/    pipeline CI/CD (ci-cd.yml) con comentarios explicativos
evidencias/           capturas y salidas de los comandos usadas en el informe
```

## Requisitos

- Git, Docker Desktop (iniciado) y un navegador web.

## Ejecución local (Windows PowerShell)

```powershell
git clone https://github.com/danielaandee1991-svg/agendaturnos-devops.git
cd agendaturnos-devops
docker compose up -d --build
docker compose ps
```

Verificación:

- Portal: http://localhost:8080
- Ruta de verificación: http://localhost:8080/verificacion.html

Detener el servicio:

```powershell
docker compose down
```

## Pruebas

Con Python 3 instalado:

```powershell
python -m unittest discover -s tests -v
```

## Pipeline CI/CD

| Job | Disparador | Depende de | Qué valida |
|---|---|---|---|
| build | push a main, pull request a main | — | La imagen Docker se construye correctamente. |
| test | igual que build | build | Pruebas de contenido, respuesta de verificacion.html, contenido de la página principal y 404 para rutas inexistentes. |
| deploy (simulado) | solo push a main | test | Levanta el servicio con `docker compose up -d --build`, comprueba `docker compose ps` y verificacion.html, y finaliza con `docker compose down`. |

Si un job falla, los jobs que dependen de él no se ejecutan.

## Evidencias

La carpeta `evidencias/` contiene las capturas y las salidas de los comandos (`docker logs`, `docker stats --no-stream`, `docker compose ps`) que se analizan en el informe de la Tarea Unidad 3.

## Seguridad

El repositorio no contiene credenciales, tokens ni datos personales. El archivo `.env` está excluido mediante `.gitignore`.
