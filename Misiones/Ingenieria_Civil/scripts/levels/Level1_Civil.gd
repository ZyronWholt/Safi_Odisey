extends "res://Misiones/Ingenieria_Civil/scripts/core/LevelBase.gd"
var measured := false
var walls := false
var openings := false
var dimensioned := false
func _define() -> void:
 level_index=1; theme="plan"; semester_text="Primer semestre"; subject_text="Dibujo en Ingeniería Civil"; code_text="CIV-101"; professor_name="Arq. / Ing. Morales"
 mission_title="Elaborar el plano básico de una habitación"
 mission_text="Levanta las dimensiones del espacio, traza muros a escala, ubica puertas y ventanas y agrega cotas y etiquetas con criterios de dibujo técnico."
 steps=["Identificar y registrar las medidas del espacio","Trazar muros y tabiques con líneas rectas y a escala","Representar puertas, ventanas y vanos","Acotar, etiquetar y especificar los elementos del plano"]
 step_hints=["Usa la cinta métrica en las cuatro esquinas para registrar largo y ancho de la habitación.","Lleva el plano a la mesa de dibujo y traza el perímetro de los muros con precisión.","Coloca la puerta y la ventana en los vanos indicados del plano.","Usa la regla y la escuadra para añadir cotas, nombres y escala al dibujo."]
 par_time=260.0; start_cell=Vector2i(3,16); blank_map()
func _intro_lines() -> Array:
 return ["Ing. Morales|Bienvenido a la obra de una vivienda en construcción. En esta zona de replanteo convertirás las medidas de una habitación en un plano claro y normalizado.","Ing. Morales|Primero registra sus dimensiones; después traza muros, ubica aberturas y termina con cotas y etiquetas.","Ing. Morales|La precisión importa: trabaja a escala y revisa cada medida antes de entregar el plano."]
func _build_level() -> void:
 add_professor(cpos(4,16))
 var tape=add_station("civil_tape",cpos(5,3),"Medir el espacio",_on_measure,Vector2(24,20),48); tape.set_caption("Cinta métrica")
 var board=add_station("civil_blueprint",cpos(15,3),"Mesa de dibujo",_on_walls,Vector2(42,22),52); board.set_caption("Mesa de dibujo")
 var door=add_station("civil_door",cpos(24,5),"Insertar puerta",_on_openings,Vector2(22,20),45); door.set_caption("Puerta")
 var win=add_station("civil_window",cpos(24,9),"Insertar ventana",_on_openings,Vector2(22,20),45); win.set_caption("Ventana")
 var ruler=add_station("civil_level",cpos(15,15),"Acotar y etiquetar",_on_dimensions,Vector2(24,20),48); ruler.set_caption("Regla y escuadra")
 # Obra de vivienda: losa, muros en levantamiento y materiales acopiados.
 add_decor("civil_scaffold",cpos(10,7),Vector2(34,20))
 add_decor("civil_bricks",cpos(26,4),Vector2(28,18))
 add_decor("civil_formwork",cpos(8,14),Vector2(28,18))
 add_decor("civil_cones",cpos(27,15))
 add_decor("civil_crane",cpos(18,5))
func _on_measure() -> void:
 if measured: toast("Medidas registradas: habitación de 4.00 m × 3.00 m.",UiKit.C_INFO); return
 var ok: bool = await run_quiz("LEVANTAMIENTO DEL ESPACIO","La habitación mide 4.00 m de largo por 3.00 m de ancho. ¿Qué área debes registrar?",["12 m²","7 m²","14 m²","24 m²"],0,"Área = largo × ancho = 4.00 × 3.00 = 12 m². Registra ambas dimensiones y sus unidades.")
 if ok: measured=true; step_done(0)
func _on_walls() -> void:
 if not measured: toast("Primero mide y registra largo y ancho.",UiKit.C_INFO); return
 if walls: toast("El perímetro de muros ya está trazado a escala.",UiKit.C_INFO); return
 var ok: bool = await run_timing("TRAZO DE MUROS","Mantén las líneas rectas y detén el cursor dentro de la zona de precisión para completar los cuatro lados.",3)
 if ok: walls=true; step_done(1)
func _on_openings() -> void:
 if not walls: toast("Primero traza los muros de la habitación.",UiKit.C_INFO); return
 if openings: toast("Puerta y ventana ubicadas en sus vanos.",UiKit.C_INFO); return
 var ok: bool = await run_quiz("ABERTURAS DEL PLANO","¿Cómo deben representarse puertas y ventanas en un plano arquitectónico?",["Con su ubicación y dimensiones reales, usando símbolos convencionales","Como adornos sin medidas","Fuera del perímetro de los muros","Sin indicar el sentido de apertura"],0,"Las aberturas deben respetar su ubicación y dimensiones reales y representarse con simbología clara.")
 if ok: openings=true; step_done(2)
func _on_dimensions() -> void:
 if not openings: toast("Primero inserta la puerta y la ventana.",UiKit.C_INFO); return
 if dimensioned: return
 var ok: bool = await run_quiz("ACOTACIÓN Y ETIQUETADO","¿Qué información hace que el plano sea preciso y legible?",["Cotas, etiquetas, escala y especificaciones","Solo el nombre del proyecto","Colores decorativos sin unidades","Medidas aproximadas sin referencias"],0,"Las cotas, etiquetas, escala y especificaciones permiten interpretar y construir correctamente el espacio.")
 if ok:
  dimensioned=true; step_done(3); await say(["Ing. Morales|¡Plano terminado! Registraste 4.00 × 3.00 m, trazaste los muros, colocaste puerta y ventana y añadiste cotas y etiquetas.","Ing. Morales|La siguiente misión te lleva al terreno: medirás distancias, puntos de referencia y desniveles."]); complete_mission()
