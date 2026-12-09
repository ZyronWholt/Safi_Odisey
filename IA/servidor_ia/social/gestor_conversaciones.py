
from ia.gestor_ollama import generar_respuesta


class GestorConversaciones:

    def __init__(self, gestor_social):
        self.gestor_social = gestor_social

        self.perfiles = {
            "carlos": {
                "nombre": "Carlos",
                "especialidad": "Mecatrónica",
                "personalidad": "Curioso, analítico y amable"
            },
            "mariana": {
                "nombre": "Mariana",
                "especialidad": "Ingeniería Civil",
                "personalidad": "Amable, observadora y responsable"
            }
        }

    def conversar(self, npc_a, npc_b, zona, tema):

        conversacion = self.gestor_social.iniciar_conversacion(
            npc_a,
            npc_b,
            zona
        )

        if conversacion is None:
            print("No se puede iniciar la conversación.")
            return None

        try:
            print("\n=== CONVERSACIÓN TESH ===\n")

            for turno in range(4):

                npc_id = conversacion["participantes"][
                    turno % 2
                ]

                perfil = self.perfiles.get(npc_id)

                if perfil is None:
                    print(f"No existe el perfil de {npc_id}")
                    break

                historial = "\n".join(
                    f"{mensaje['npc']}: {mensaje['mensaje']}"
                    for mensaje in conversacion["historial"]
                )

                prompt = f"""
Eres {perfil['nombre']}, un NPC del universo TESH.

Tu especialidad es: {perfil['especialidad']}.

Tu personalidad es: {perfil['personalidad']}.

Estás conversando con otro NPC de TESH.

Tema de conversación: {tema}

Historial:
{historial}

Responde como tu personaje.
Respeta tu especialidad y personalidad.
No inventes conocimientos que no tienes.
Responde de forma natural y breve.
No escribas el nombre del personaje antes de hablar.
"""

                respuesta = generar_respuesta(prompt)

                if not respuesta:
                    print("No se pudo generar la respuesta.")
                    break

                mensaje = {
                    "npc": perfil["nombre"],
                    "mensaje": respuesta
                }

                conversacion["historial"].append(mensaje)

                print(f"{perfil['nombre']}: {respuesta}\n")

            return conversacion

        finally:
            self.gestor_social.finalizar_conversacion(
                conversacion["id"]
            )
