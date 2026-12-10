import requests

url = "http://127.0.0.1:8000/dialogo"
datos = {
    "npc_id": "ISC_001",
    "mensaje": "Hola, ¿qué carrera estudias?"
}

print("🔄 Enviando pregunta al backend local...")
respuesta = requests.post(url, json=datos)

print("\n✅ Respuesta del servidor:")
print(respuesta.json())