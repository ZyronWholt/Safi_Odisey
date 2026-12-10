"""
Backend seguro para Safi_Odisey.
Puente entre Godot y Groq. La API Key NUNCA llega al juego.
"""

import os
import json
import requests
from pathlib import Path
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

# =========================================
# CONFIGURACIÓN
# =========================================

app = FastAPI(title="Safi_Odisey Backend")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ⚠️ API KEY: lee de variable de entorno (recomendado)
API_KEY = os.environ.get("GROQ_API_KEY")

# 🔧 ESTAS DOS LÍNEAS FALTABAN (¡aquí estaba el error!)
MODELO = "openai/gpt-oss-20b"
URL_GROQ = "https://api.groq.com/openai/v1/chat/completions"

# =========================================
# CATÁLOGO DE NPCs
# =========================================

BASE_DIR = Path(__file__).resolve().parent
POSIBLES_RUTAS = [
    BASE_DIR / "catalogo_npc.json",
    BASE_DIR.parent / "NPCs_TESH" / "catalogo_npc.json",
    BASE_DIR.parent / "catalogo_npc.json",
]

CATALOGO: dict = {}
for ruta in POSIBLES_RUTAS:
    if ruta.exists():
        try:
            with open(ruta, "r", encoding="utf-8") as f:
                CATALOGO = json.load(f)
            print(f"✅ Catálogo cargado desde: {ruta}")
            break
        except Exception as e:
            print(f"⚠️ No se pudo leer {ruta}: {e}")

if not CATALOGO:
    print("⚠️ No se encontró catalogo_npc.json. Los NPCs usarán datos genéricos.")


def obtener_datos_npc(npc_id: str) -> dict:
    if not CATALOGO:
        return {"nombre": npc_id.replace("_", " "), "especialidad": "Vida universitaria"}

    if isinstance(CATALOGO, list):
        for npc in CATALOGO:
            if str(npc.get("id", "")) == npc_id:
                return npc
        return {"nombre": npc_id.replace("_", " "), "especialidad": "Vida universitaria"}

    if npc_id in CATALOGO:
        return CATALOGO[npc_id]

    for key, value in CATALOGO.items():
        if key.lower() == npc_id.lower():
            return value

    return {"nombre": npc_id.replace("_", " "), "especialidad": "Vida universitaria"}


def obtener_especialidad(npc_id: str) -> str:
    if npc_id.startswith("BIO"):
        return "Biología"
    elif npc_id.startswith("GASTRO"):
        return "Gastronomía"
    elif npc_id.startswith("ADMIN"):
        return "Administración"
    elif npc_id.startswith("IC_"):
        return "Ingeniería Civil"
    elif npc_id.startswith("ID_"):
        return "Ingeniería Industrial"
    elif npc_id.startswith("IM_"):
        return "Ingeniería Mecatrónica"
    elif npc_id.startswith("ISC_"):
        return "Ingeniería en Sistemas Computacionales"
    return "Vida universitaria"


def construir_prompt_sistema(npc_id: str, nombre_npc: str | None = None) -> str:
    datos = obtener_datos_npc(npc_id)
    nombre = nombre_npc if nombre_npc is not None else datos.get("nombre", npc_id.replace("_", " "))
    especialidad = datos.get("especialidad", obtener_especialidad(npc_id))
    personalidad = datos.get("personalidad", datos.get("comentario", ""))

    base = (
        f"Eres {nombre}, un personaje del videojuego Safi_Odisey ambientado en una universidad. "
        f"Representas la carrera de {especialidad}. "
    )
    if personalidad:
        base += f"Tu personalidad: {personalidad}. "

    base += (
        "Responde SIEMPRE en español, en máximo 2 oraciones cortas, "
        "con tono natural de NPC de videojuego. "
        "No uses markdown, no uses asteriscos, no uses viñetas. "
        "Si no sabes algo, responde con algo genérico pero amable."
    )
    return base


# =========================================
# MODELO DE REQUEST
# =========================================

class DialogoRequest(BaseModel):
    npc_id: str
    mensaje: str
    nombre_npc: str | None = Field(
        default=None,
        max_length=40,
        pattern=r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?: [A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$",
    )


# =========================================
# ENDPOINT PRINCIPAL (el que Godot llama)
# =========================================

@app.post("/dialogo")
def dialogo(req: DialogoRequest):

    if not API_KEY or API_KEY == "gsk_TU_API_KEY_AQUI":
        raise HTTPException(
            status_code=500,
            detail="API Key de Groq no configurada en el servidor."
        )

    payload = {
        "model": MODELO,
        "messages": [
            {"role": "system", "content": construir_prompt_sistema(req.npc_id, req.nombre_npc)},
            {"role": "user", "content": req.mensaje}
        ],
        "temperature": 0.7,
        "max_tokens": 200
    }

    headers = {
        "Content-Type": "application/json",
        "Authorization": f"Bearer {API_KEY}"
    }

    try:
        r = requests.post(URL_GROQ, headers=headers, json=payload, timeout=30)

        if r.status_code != 200:
            print(f"⚠️ Groq respondió {r.status_code}: {r.text}")
            return {"respuesta": "El servidor de IA tuvo un problema. Inténtalo de nuevo."}

        data = r.json()

        respuesta = ""
        if "choices" in data and len(data["choices"]) > 0:
            respuesta = data["choices"][0].get("message", {}).get("content", "")

        respuesta = respuesta.strip()

        if not respuesta:
            return {"respuesta": "El NPC no pudo responder esta vez."}

        return {"respuesta": respuesta}

    except requests.exceptions.Timeout:
        return {"respuesta": "La IA tardó demasiado en responder. Inténtalo de nuevo."}
    except requests.exceptions.ConnectionError:
        return {"respuesta": "No hay conexión con el servicio de IA."}
    except Exception as e:
        print(f"❌ Error inesperado: {e}")
        return {"respuesta": "Ocurrió un error inesperado."}


# =========================================
# ENDPOINT DE PRUEBA
# =========================================

@app.get("/")
def raiz():
    return {
        "status": "ok",
        "mensaje": "Backend de Safi_Odisey corriendo",
        "modelo": MODELO,
        "npcs_cargados": len(CATALOGO) if isinstance(CATALOGO, dict) else "lista"
    }


# =========================================
# EJECUCIÓN
# =========================================

if __name__ == "__main__":
    import uvicorn
    port = int(os.environ.get("PORT", 8000))
    uvicorn.run(app, host="0.0.0.0", port=port)