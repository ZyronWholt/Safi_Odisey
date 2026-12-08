# Integrar la misión de Gastronomía a tu juego (Godot 4.7)

Versión para el proyecto Safi_Odisey: la carpeta debe quedar en **res://Misiones/gastronomia/**.

Esta carpeta `gastronomia/` es el minijuego ya preparado para meterse dentro de OTRO proyecto:
todas las rutas apuntan a `res://Misiones/gastronomia/...` y sus autoloads se llaman `GastroGame`,
`GastroAssets` y `GastroSfx` para que no choquen con los de tu juego.

## Paso 1. Copiar la carpeta
Conserva la carpeta dentro de `Misiones/`, junto a las demás misiones: debe quedar
`Misiones/gastronomia/assets`, `Misiones/gastronomia/scripts`, etc.
No la muevas a otra carpeta: las rutas dentro de los scripts dependen de esa ubicación.
Al abrir Godot importará los sprites solo (unos segundos).

## Paso 2. Registrar los autoloads
Proyecto > Configuración del proyecto > pestaña **Autoload (Globales)**. Agrega, EN ESTE ORDEN:

| Nombre        | Ruta                                              |
|---------------|---------------------------------------------------|
| GastroAssets  | res://Misiones/gastronomia/scripts/autoload/Assets.gd      |
| GastroSfx     | res://Misiones/gastronomia/scripts/autoload/Sfx.gd         |
| GastroGame    | res://Misiones/gastronomia/scripts/autoload/Game.gd        |

(Los nombres deben ser exactamente esos.)

## Paso 3. Resolución
El minijuego está diseñado a **1280 x 720** con Stretch Mode = `canvas_items`.
Si tu juego usa otra resolución, ponle la misma en Proyecto > Configuración > Display > Window
(o avísame y lo adapto).

## Paso 4. La puerta del salón
En la escena donde camina tu personaje:
1. Agrega un nodo **Area2D** en la puerta del salón, con un **CollisionShape2D** hijo que cubra la entrada.
2. Asígnale el script `res://Misiones/gastronomia/integracion/PuertaSalon.gd`.
3. En el Inspector elige el **Nivel** (1 Microbiología, 2 Bases culinarias, 3 Cocina mexicana,
   4 Panadería, 5 Coctelería; 0 = abrir el mapa de la cocina-escuela).
4. Tu personaje debe estar en el grupo **player** (Nodo > Grupos > escribir `player` > Añadir).
   Revisa que la capa/máscara de colisión del Area2D coincida con la de tu personaje.

Al acercarse aparece "Presiona E para entrar…"; con E/Espacio se abre la misión.
Si desmarcas `con_tecla`, la misión inicia en cuanto el jugador toca la puerta.

## Paso 5. Regresar al juego y guardar la misión
Al ganar ("Continuar") o al salir ("Salir de la misión") se vuelve a la misma escena de tu juego.
En el `_ready()` del script de esa escena pega lo que está en `EjemploMundo.gd`:
- `GastroGame.take_return_position()` → para que el jugador reaparezca frente a la puerta.
- `GastroGame.take_last_result()` → `{nivel, completada, estrellas, puntos}` como resumen del resultado que también queda registrado en Supabase.
- `GastroGame.is_level_completed(n)` → saber en cualquier momento si ya pasó ese semestre.

El progreso se carga y guarda en Supabase para el UID autenticado; el estado en memoria es solo una caché temporal. Para habilitar la integración, aplica las migraciones necesarias y despliega `supabase/functions/mission-progress` y `supabase/functions/delete-account` con `supabase functions deploy mission-progress` y `supabase functions deploy delete-account`. La función de eliminación autentica al usuario y borra solo su propia cuenta.

## Abrir la misión desde otro lado (NPC, menú, etc.)
```gdscript
GastroGame.start_mission(2, get_tree().current_scene.scene_file_path, $Jugador.global_position)
```
