
import time
import uuid


class GestorSocial:

    def __init__(self):
        self.conversaciones_activas = {}
        self.npc_ocupados = {}
        self.tiempos_espera = {}

        self.espera_conversacion = 60
        self.max_conversaciones = 1

    def pueden_conversar(self, npc_a, npc_b):

        if npc_a == npc_b:
            return False

        if npc_a in self.npc_ocupados:
            return False

        if npc_b in self.npc_ocupados:
            return False

        ahora = time.time()

        espera_a = self.tiempos_espera.get(npc_a, 0)
        espera_b = self.tiempos_espera.get(npc_b, 0)

        if ahora < espera_a or ahora < espera_b:
            return False

        if len(self.conversaciones_activas) >= self.max_conversaciones:
            return False

        return True

    def iniciar_conversacion(self, npc_a, npc_b, zona):

        if not self.pueden_conversar(npc_a, npc_b):
            return None

        conversacion_id = str(uuid.uuid4())

        conversacion = {
            "id": conversacion_id,
            "participantes": [npc_a, npc_b],
            "zona": zona,
            "estado": "ACTIVA",
            "historial": [],
            "inicio": time.time()
        }

        self.conversaciones_activas[conversacion_id] = conversacion

        self.npc_ocupados[npc_a] = conversacion_id
        self.npc_ocupados[npc_b] = conversacion_id

        print(f"Conversación iniciada: {npc_a} y {npc_b}")

        return conversacion

    def finalizar_conversacion(self, conversacion_id):

        conversacion = self.conversaciones_activas.pop(
            conversacion_id, None
        )

        if conversacion is None:
            return False

        for npc in conversacion["participantes"]:
            self.npc_ocupados.pop(npc, None)

            self.tiempos_espera[npc] = (
                time.time() + self.espera_conversacion
            )

        print(
            f"Conversación finalizada: "
            f"{conversacion['participantes']}"
        )

        return True
