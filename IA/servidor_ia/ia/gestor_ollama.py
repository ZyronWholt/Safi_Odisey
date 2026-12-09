
import requests

OLLAMA_URL = "http://localhost:11434/api/generate"
MODELO = "qwen2.5:3b"


def generar_respuesta(prompt):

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

        return resultado["response"].strip()

    except requests.RequestException as error:
        print(f"Error al conectar con Ollama: {error}")
        return None

    except (KeyError, ValueError) as error:
        print(f"Error en la respuesta de Ollama: {error}")
        return None
