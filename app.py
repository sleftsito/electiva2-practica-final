from flask import Flask, jsonify

app = Flask(__name__)


def greeting(name: str = "mundo") -> str:
    return f"¡Hola, {name}!"


@app.get("/")
def home():
    return f"""<!doctype html>
<html lang="es">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Práctica final DevOps</title>
</head>
<body>
    <h1>{greeting()}</h1>
    <p>Práctica final de integración y despliegue continuo.</p>
</body>
</html>"""


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/favicon.ico")
def favicon():
    return "", 204
