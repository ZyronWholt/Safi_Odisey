# Misiones de Administración — SAFI Odyssey

Módulo integrado al proyecto principal (`ZyronWholt/Safi_Odisey`). No es otro proyecto de Godot. No reemplaza el HUD, el mapa, los NPC globales, la música, el login ni las misiones de otras carreras.

## Accesos

- Cafetería real del mapa, `(480, -32)`: acercarse al letrero y pulsar **E**. Inicio, selección de los tres niveles, introducción y misión Organiza la cafetería.
- Frente al edificio F, debajo de la cancha, `(2528, -920)`: acercarse al letrero de Administración y pulsar **E**. Inicio y selección entre El misterio de las cuentas y La feria del presupuesto, con tres niveles cada una. Este acceso queda separado del área existente de Mecatrónica, que se conserva.
- Gastronomía conserva su propia entrada original; la cafetería de Administración es independiente de esa carrera.
- Desde el menú se puede regresar al campus; `EstadoJugador` conserva la posición desde la que se entró. Las misiones regresan al menú de la zona que corresponda.

## Progresión

- Cafetería: 5/8/12 pedidos y 3/5/8 limpiezas.
- Cuentas: 3/5/7 comprobantes y 1/1/2 diferencias.
- Presupuesto: 3/4/5 materiales, con restricciones de precio, cantidad y plazo.
- Puntos máximos por nivel: 100/150/200. Tres estrellas equivalen al 100% de los puntos; dos al 80%; una al 60%. Se conserva únicamente el mejor resultado por nivel en memoria durante la sesión.

`ProgresoAdmin` administra el avance temporal de estas misiones. No acredita monedas, créditos ni experiencia al HUD. No se escribe en disco ni en Supabase; al cerrar sesión se reinicia el estado de las misiones.

## Pruebas antes del merge

1. Abrir el `project.godot` original del equipo en Godot 4.7 y ejecutar el proyecto.
2. Confirmar que aparecen los dos accesos en sus ubicaciones y que E abre únicamente el menú correspondiente. Comprobar también que Mecatrónica y Gastronomía siguen funcionando.
3. Probar selección, instrucciones, nivel 1, resultados, desbloqueo del nivel 2 y retorno al campus en cada misión. Verificar que los resultados muestren estrellas y puntos, que los mejores resultados no se acumulen al repetir y que el HUD no reciba créditos ni XP.
4. Comprobar que la rama contiene únicamente `Misiones/Administracion/`, las dos instancias nuevas de `Mapa_TESH/mapa_tesh.tscn` y el autoload añadido a `project.godot`.

Se comprobaron estáticamente las rutas de recursos y los fragmentos de integración contra la rama main consultada; falta ejecutar el proyecto completo en Godot.
