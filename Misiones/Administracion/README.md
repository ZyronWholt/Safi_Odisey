# Misiones de Administración — SAFI Odyssey

Módulo integrado al proyecto principal (`ZyronWholt/Safi_Odisey`). No es otro proyecto de Godot. No reemplaza el HUD, el mapa, los NPC globales, la música, el login ni las misiones de otras carreras.

## Accesos

- Cafetería real del mapa, `(480, -32)`: acercarse al letrero y pulsar **E**. Inicio, selección de los tres niveles, introducción y misión Organiza la cafetería.
- Frente al edificio F, debajo de la cancha, `(2528, -920)`: acercarse al letrero de Administración y pulsar **E**. Inicio y selección entre El misterio de las cuentas y La feria del presupuesto, con tres niveles cada una. Este acceso queda separado del área existente de Mecatrónica, que se conserva.
- Gastronomía conserva su propia entrada original; la cafetería de Administración es independiente de esa carrera.
- Desde el menú se puede regresar al campus; `EstadoJugador` conserva la posición desde la que se entró y Supabase la restaura al volver a iniciar sesión. La posición del campus se sincroniza periódicamente. Las misiones regresan al menú de la zona que corresponda.

## Progresión

- Cafetería: 5/8/12 pedidos y 3/5/8 limpiezas.
- Cuentas: 3/5/7 comprobantes y 1/1/2 diferencias.
- Presupuesto: 3/4/5 materiales, con restricciones de precio, cantidad y plazo.
- Puntos máximos por nivel: 100/150/200. Tres estrellas equivalen al 100% de los puntos; dos al 80%; una al 60%. Se conserva únicamente el mejor resultado por nivel en Supabase.

`ProgresoAdmin` carga las estrellas, puntos, errores y tiempos desde Supabase y registra allí cada resultado. El primer intento completado de cada nivel acredita sus puntos como créditos (1 punto = 1 crédito) al monedero del UID. Los intentos posteriores y los reinicios del progreso no vuelven a acreditar ese nivel. La migración 005 acredita también el primer intento histórico de cada nivel. El estado en memoria solo es una copia temporal para la interfaz; al cerrar sesión se descarta. El tiempo total de juego y la posición del jugador también se guardan en Supabase.

## Requisitos de Supabase

1. Aplicar las migraciones pendientes en orden: `202612080001_mission_progress.sql`, `202612080002_player_state_playtime.sql`, `202612080003_consistent_mission_best.sql`, `202612080004_remove_legacy_profile_trigger.sql`, `202612080005_mission_points_as_credits.sql` y `202612090001_player_skin_shop.sql`. La migración 005 crea un registro único de recompensas por UID y nivel y acredita el primer intento histórico. La migración 006 establece los topes de puntos, el catálogo, las compras transaccionales y el equipamiento de skins, validando todo con el UID autenticado.
2. Desplegar `mission-progress` y `delete-account` con `supabase functions deploy mission-progress` y `supabase functions deploy delete-account`. La segunda valida la sesión y elimina únicamente al usuario autenticado mediante Auth Admin.
3. Las credenciales de servidor deben permanecer en los secretos de Supabase. No se debe conceder al cliente permiso directo para insertar ni borrar intentos o cuentas.

## Pruebas antes del merge

1. Abrir el `project.godot` original del equipo en Godot 4.7 y ejecutar el proyecto.
2. Confirmar que aparecen los dos accesos en sus ubicaciones y que E abre únicamente el menú correspondiente. Comprobar también que Mecatrónica y Gastronomía siguen funcionando.
3. Probar selección, instrucciones, nivel 1, resultados, desbloqueo del nivel 2 y retorno al campus en cada misión. Verificar que los resultados muestren estrellas y puntos, que el primer resultado acredite sus puntos como créditos, que repetir o reiniciar el nivel no duplique la recompensa y que el HUD refleje el saldo actualizado.
4. Cerrar sesión y volver a entrar; comprobar que niveles, puntos y estrellas se cargan desde Supabase para el UID autenticado y que reiniciar el progreso de una misión elimina solo los intentos de esa misión.
5. En el HUD, comprar una skin con créditos, equiparla, volver a TESH SAFI sin costo y comprobar que el saldo y la skin equipada persisten al cerrar sesión y volver a entrar.

## Tienda de skins

Los 29 niveles que guardan resultados pueden acreditar como máximo 13.740 créditos con puntuación perfecta en el primer intento: Biología (1.665), Ingeniería Industrial (1.825), Ingeniería Civil (1.400), Mecatrónica (1.500), Sistemas (1.200), Gastronomía (4.800) y Administración (1.350). Cada nivel acredita solo el primer intento. La migración 006 establece estos topes en Supabase y cada juego limita también su marcador al mismo máximo por nivel; no modifica créditos ya acreditados por intentos históricos. Las siete skins distintas de TESH SAFI suman 9.100 créditos; las seis completas disponibles ahora cuestan 7.600. TESH SAFI es gratuita y siempre se puede volver a equipar. La skin de Ingeniería Industrial cuesta 1.500 créditos, pero no se puede comprar hasta que exista `Safis/Safi_Industrial/Safi_Industrial_Frontal.png`, recurso que falta actualmente. Cuando se agregue, habilítala en el catálogo con `UPDATE public.skin_catalog SET purchasable = true WHERE skin_code = 'industrial';`.
