# Ingeniería Industrial Quest (Godot 4.7)

Videojuego 2D cenital de exploración y aprendizaje con tres misiones temáticas de Ingeniería Industrial.

| Misión | Área | Actividad |
|---|---|---|
| 1 | Dibujo Industrial | Representar una pieza con vistas y cotas, utilizando herramientas de dibujo |
| 2 | Electricidad y Electrónica Industrial | Identificar componentes y construir un circuito eléctrico básico |
| 3 | Metrología y Normalización | Medir piezas, comparar dimensiones y elaborar un reporte de inspección |

## Cómo abrirlo
1. Abre Godot 4.7 o compatible.
2. Importa la carpeta que contiene `project.godot`.
3. Ejecuta con F5.

## Controles
WASD / flechas: mover · E o Espacio: interactuar/confirmar · Q: soltar objeto · Esc/P: pausa.

## Estructura
`assets/sprites/`: recursos pixel art · `scenes/`: menú y misiones · `scripts/autoload/`: progreso y recursos globales · `scripts/core/`: movimiento, HUD, interacción y minijuegos · `scripts/levels/`: lógica de cada misión · `scripts/ui/`: menú, selección y cierre.

El juego conserva la base de exploración y progreso del proyecto original, pero las tres misiones, sus objetivos, diálogos, estaciones y escenarios se adaptaron a Ingeniería Industrial.


Actualización visual: el menú y la tarjeta de Electricidad y Electrónica Industrial utilizan ahora un diagrama esquemático de circuito propio. Se eliminó la protoboard de esos espacios visuales.


### Fondo del menú
El menú principal utiliza una ilustración de un salón-taller de Ingeniería Industrial, con mesas de dibujo técnico, pizarrón de procesos, herramientas de medición, estanterías de piezas y equipo de taller. El fondo se conserva al regenerar recursos mediante `tools/generate_assets.py`.


### Actualización de misiones 2 y 3
- **Electricidad y Electrónica Industrial:** los componentes se instalan en una secuencia lógica (batería, cable, LED e interruptor), con retroalimentación por cada conexión, un reto de precisión y una comprobación final de encendido.
- **Metrología y Normalización:** el jugador prepara el instrumento, transporta tres muestras al banco, responde retos de lectura para registrar medidas, realiza una verificación de precisión y entrega un reporte de calidad.


## Integración en SAFI Odisey
Este proyecto está integrado dentro de `Safi_Odisey/Misiones/Ingenieria_Industrial/`.
Desde el salón se abre con el botón **MISIÓN: INGENIERÍA INDUSTRIAL**.
El menú de las misiones incluye **Volver a SAFI Odisey** para regresar al salón.
Las misiones son Dibujo Industrial, Electricidad y Electrónica Industrial, y Metrología y Normalización.

Al integrar esta carpeta en otro proyecto, registra también estos autoloads en
**Proyecto > Configuración del proyecto > Autoload**. Los nombres deben coincidir
con los que usan los scripts:

| Nombre | Ruta |
|---|---|
| `Assets` | `res://Misiones/Ingenieria_Industrial/scripts/autoload/Assets.gd` |
| `Game` | `res://Misiones/Ingenieria_Industrial/scripts/autoload/Game.gd` |
| `Sfx` | `res://Misiones/Ingenieria_Industrial/scripts/autoload/Sfx.gd` |

Si el proyecto anfitrión ya usa alguno de esos nombres, cambia el nombre del
autoload y actualiza sus referencias en los scripts de esta carpeta para evitar
colisiones. Sin estos autoloads Godot no puede resolver los identificadores
globales usados por las escenas y puede reportar errores de análisis al cargar
los niveles.
