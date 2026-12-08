# Misiones de Administración — SAFI Odyssey

Módulo integrado al proyecto principal (`ZyronWholt/Safi_Odisey`). No es otro proyecto de Godot. No reemplaza el HUD, el mapa, los NPC globales, la música, el login ni las misiones de otras carreras.

## Accesos

- Cafetería real del mapa, `(480, -32)`: acercarse al letrero y pulsar **E**. Inicio, selección de los tres niveles, introducción y misión Organiza la cafetería.
- Frente al edificio H, debajo de la cancha, `(3520, -880)`: acercarse al letrero de Administración y pulsar **E**. Inicio y selección entre El misterio de las cuentas y La feria del presupuesto, con tres niveles cada una. Este acceso queda separado del área existente de Mecatrónica, que se conserva.
- Gastronomía conserva su propia entrada original; la cafetería de Administración es independiente de esa carrera.
- Desde el menú se puede regresar al campus; `EstadoJugador` conserva la posición desde la que se entró. Las misiones regresan al menú de la zona que corresponda.

## Progresión

- Cafetería: 5/8/12 pedidos y 3/5/8 limpiezas.
- Cuentas: 3/5/7 comprobantes y 1/1/2 diferencias.
- Presupuesto: 3/4/5 materiales, con restricciones de precio, cantidad y plazo.
- Primera victoria de cada nivel: 10/15/20 créditos y 25/40/60 XP. Repetir no duplica el premio en la misma sesión. Las estrellas conservan el mejor resultado.

`ProgresoAdmin` administra los niveles de estas tres misiones y acredita las recompensas al singleton `Progreso` del equipo. Se respeta la política actual del proyecto: el progreso vive durante la sesión, no se escribe en disco ni en Supabase. Al cerrar sesión o cambiar de perfil se reinicia el estado de las misiones.

## Pruebas antes del merge

1. Abrir el `project.godot` original del equipo en Godot 4.7 y ejecutar el proyecto.
2. Confirmar que aparecen los dos accesos en sus ubicaciones y que E abre únicamente el menú correspondiente. Comprobar también que Mecatrónica y Gastronomía siguen funcionando.
3. Probar selección, instrucciones, nivel 1, resultados, desbloqueo del nivel 2 y retorno al campus en cada misión. Verificar que las monedas y XP aparezcan en el HUD.
4. Comprobar que la rama contiene únicamente `Misiones/Administracion/`, las dos instancias nuevas de `Mapa_TESH/mapa_tesh.tscn` y el autoload añadido a `project.godot`.

Se comprobaron estáticamente las rutas de recursos y los fragmentos de integración contra la rama main consultada; falta ejecutar el proyecto completo en Godot.
