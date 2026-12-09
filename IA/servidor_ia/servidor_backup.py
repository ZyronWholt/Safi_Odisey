
from fastapi import FastAPI
from pydantic import BaseModel
import requests

app = FastAPI(title="TESH - Servidor de IA")

OLLAMA_URL = "http://localhost:11434/api/generate"
MODELO = "qwen2.5:3b"


class MensajeNPC(BaseModel):
    npc_id: str
    mensaje: str


@app.get("/")
def inicio():
    return {
        "estado": "correcto",
        "mensaje": "Servidor TESH conectado a Ollama"
    }


@app.post("/dialogo")
def dialogo(datos: MensajeNPC):

    prompt = f"""
    Eres el personaje {datos.npc_id} del universo TESH.
    Responde de forma natural y coherente como ese personaje.

    Mensaje recibido: {datos.mensaje}
    """

    try:
        respuesta = requests.post(
            OLLAMA_URL,
            json={
                "model": MODELO,
                "prompt": prompt,
                "stream": False
            },
            timeout=180
        )

        respuesta.raise_for_status()
        resultado = respuesta.json()

        return {
            "npc": datos.npc_id,
            "respuesta": resultado["response"]
        }

    except requests.RequestException as error:
        return {
            "npc": datos.npc_id,
            "error": str(error)
        }
