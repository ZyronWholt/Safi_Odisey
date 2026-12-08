# Chef Quest: Gastronomía (Godot 4.7.2)

Mini videojuego 2D con vista cenital, hecho con la misma estructura que *Mecatrónica Quest*.
**Cada semestre es un nivel** con una materia de Gastronomía, y **cada objetivo de la misión es un minijuego**.

| Nivel | Materia | Misión | Minijuegos |
|---|---|---|---|
| 1 | Microbiología de alimentos | Separar los alimentos con problemas de conservación y contaminación | Lupa para identificar contaminados, banda clasificadora, lavar y desinfectar (las bacterias se multiplican) |
| 2 | Bases culinarias | Preparar un platillo sencillo con distintos cortes y una cocción | Separar, lavar, elegir el cuchillo correcto, cortes al ritmo del cuchillo (juliana, brunoise, bastones, rodajas), control de fuego (hervir, freír, hornear, asar o saltear), emplatar |
| 3 | Cocina mexicana | Identificación y elaboración de mole | Encontrar los ingredientes del mole, limpiar, tostar en el comal sin quemar, moler en molcajete (círculos con el ratón), cocinar y remover en la cazuela, presentar |
| 4 | Panadería | Elaboración de una canasta de panes | Atrapar ingredientes, medir en báscula, amasar, fermentación (cerrar la ventana fría), dividir y dar forma al ritmo (conchas, bolillos o cuernitos), programar el horno y sacar el pan dorado |
| 5 | Coctelería | Bebida con ingredientes y elementos decorativos (sin alcohol) | Reconocer utensilios, atrapar ingredientes, lavar y cortar fruta, medir con jigger, agitar el shaker, elegir el vaso, decorar, servir al cliente |

## Cómo abrirlo
1. Usa **Godot 4.7.2** (versión estándar, no .NET), igual que el proyecto original.
2. Importa la carpeta (archivo `project.godot`). La primera vez Godot importa los sprites (unos segundos).
3. Presiona **F5**. La escena principal es `scenes/main_menu.tscn` (registro del chef).

## Flujo
**Registro del chef** (escribes tu nombre, que se usa en los diálogos) → **Mapa de la cocina-escuela**
(cada semestre es una estación: almacén, cocina, fogón mexicano, panadería y barra) → nivel → al terminar regresas al mapa.

## Controles
WASD / flechas: mover · E o Espacio: interactuar/confirmar · Q: soltar objeto · Esc/P: pausa.
En los minijuegos se usa el ratón (clic, mover, girar, mantener) o el teclado (E/Espacio, flechas, R para remover, teclas 1-9).
Esc dentro de un minijuego lo cierra sin penalización (puedes volver a intentarlo).

## Estructura
```
assets/sprites/              PNG pixel art (generados por tools/generate_assets.py)
scenes/                      escenas mínimas (cada una solo apunta a su script)
scripts/autoload/            Game (progreso, nombre del chef, escenas), Assets (texturas), Sfx (sonidos sintetizados)
scripts/core/                LevelBase, Player, Hud, Dialogue, Hazard, Interactable, Quiz...
scripts/core/minigames/      MiniGame (base) y los 14 minijuegos:
                             SpotGame, SortGame, ScrubGame, PickGame, CutGame, HeatGame, ToastGame,
                             MotionGame, CatchGame, PourGame, ProofGame, SequenceGame, PlateGame, OvenGame
scripts/levels/              Level1..Level5 (heredan de LevelBase)
scripts/ui/                  MainMenu (registro), LevelSelect (mapa de la cocina), Ending
tools/generate_assets.py     regenera todos los gráficos (requiere Pillow y numpy)
```
El progreso (semestres desbloqueados, estrellas y puntos) se carga y guarda en Supabase para el UID autenticado; el nombre del chef se guarda en `profiles.display_name`. Los datos en memoria son solo caché de interfaz y no se escriben en disco. El botón "Modo prueba" desbloquea semestres únicamente durante esa sesión.

## Agregar un semestre
1. Crea `scripts/levels/Level6_X.gd` con `extends "res://scripts/core/LevelBase.gd"` y sobrescribe
   `_define()`, `_intro_lines()` y `_build_level()` (usa `add_station`, `add_item`, `add_patrol`, `add_zone`...).
2. Para un objetivo, crea un minijuego, configúralo y lánzalo: `var g = CutGame.new(); g.rounds = [...]; if await run_game(g): step_done(i)`.
3. Crea la escena `.tscn` con un `Node2D` y ese script, agrégala a `Game.LEVELS` y una posición nueva en `LevelSelect.NODES`.

## Puntuación
Cada error en un minijuego resta puntos. 3 estrellas: ≤3 errores y sin perder vidas · 2: ≤8 errores y ≤1 vida perdida · 1: el resto.
