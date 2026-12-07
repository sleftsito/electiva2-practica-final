# Práctica final DevOps: CI/CD con GitHub Actions

Aplicación web Hola Mundo en Python 3.12 y Flask, servida con Gunicorn.

## Ejecutar localmente

```sh
python -m venv .venv
# Activar el entorno virtual según el shell (en Fish: source .venv/bin/activate.fish).
python -m pip install -r requirements.txt
python -m flask --app app run --port 3000
```

Visitar http://localhost:3000/. El endpoint /health devuelve el estado de salud.

## Pruebas

```sh
python -m unittest discover -s tests -v
```

Se comprueba la función de saludo mediante dos pruebas unitarias y los endpoints mediante cuatro pruebas HTTP con el cliente de Flask.

## Docker

```sh
docker build -t electiva2-practica-final:local .
docker run --rm -p 3000:3000 electiva2-practica-final:local
```

La imagen utiliza un usuario sin privilegios y respeta la variable PORT.

## CI/CD

El workflow se ejecuta en cada push y puede lanzarse manualmente. En todas las ramas instala las dependencias y ejecuta las pruebas. Solo en main, cuando pasan, construye y prueba el contenedor, publica la imagen en Docker Hub y despliega en Render. Se usa el digest de la imagen para que producción ejecute exactamente el artefacto publicado.

### Configuración inicial del repositorio

En Settings > Secrets and variables > Actions:

| Tipo | Nombre | Valor |
| --- | --- | --- |
| Secret | DOCKERHUB_TOKEN | Token de lectura y escritura de la cuenta slefsito |
| Secret | RENDER_API_KEY | API key de Render con acceso al workspace elegido |
| Variable o secret | RENDER_OWNER_ID | ID del workspace de Render |

Los secretos del repositorio anterior no se heredan. No almacenar tokens en Git.

Docker Hub debe permitir que el repositorio slefsito/electiva2-practica-final sea público para que Render descargue la imagen. El primer push puede crearlo automáticamente.

Render crea el servicio electiva2-practica-final, plan free, región Virginia, si no existe. Los cambios posteriores despliegan una imagen nueva sobre ese servicio. El pipeline verifica el saludo (incluso con parámetros) y /health después del despliegue.

## Entregables

- GitHub: https://github.com/sleftsito/electiva2-practica-final
- Workflow: https://github.com/sleftsito/electiva2-practica-final/actions
- Docker Hub (tras publicación): https://hub.docker.com/r/slefsito/electiva2-practica-final
- URL pública: aparece en el resumen de GitHub Actions después del despliegue exitoso.

El plan gratuito puede suspender el servicio por inactividad. Este despliegue es académico y no está pensado para cargas de producción reales.
