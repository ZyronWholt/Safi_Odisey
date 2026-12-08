extends RefCounted
## Todos los importes son ficticios para la actividad educativa, expresados en pesos.
const MATERIALES := [
	{"nombre":"Paquetes de hojas", "cantidad":8, "plazo":3, "ofertas":[
		{"proveedor":"Papelería Campus", "unidades":8, "precio":160, "dias":2},
		{"proveedor":"Ahorro escolar", "unidades":6, "precio":120, "dias":1},
		{"proveedor":"Suministros TESH", "unidades":10, "precio":220, "dias":1}]},
	{"nombre":"Carteles de exposición", "cantidad":12, "plazo":3, "ofertas":[
		{"proveedor":"Impresión local", "unidades":12, "precio":240, "dias":2},
		{"proveedor":"Diseño express", "unidades":12, "precio":300, "dias":1},
		{"proveedor":"Print económico", "unidades":12, "precio":150, "dias":5}]},
	{"nombre":"Gafetes", "cantidad":20, "plazo":3, "ofertas":[
		{"proveedor":"Identidad escolar", "unidades":20, "precio":200, "dias":2},
		{"proveedor":"Eventos centro", "unidades":25, "precio":280, "dias":1},
		{"proveedor":"Accesorios MX", "unidades":15, "precio":130, "dias":2}]},
	{"nombre":"Kits de limpieza", "cantidad":5, "plazo":2, "ofertas":[
		{"proveedor":"Limpieza campus", "unidades":5, "precio":180, "dias":2},
		{"proveedor":"Mayoreo rápido", "unidades":7, "precio":230, "dias":1},
		{"proveedor":"Ahorro y más", "unidades":5, "precio":100, "dias":4}]},
	{"nombre":"Cables y extensiones", "cantidad":6, "plazo":2, "ofertas":[
		{"proveedor":"Tecnología local", "unidades":6, "precio":300, "dias":2},
		{"proveedor":"Conexión rápida", "unidades":8, "precio":380, "dias":1},
		{"proveedor":"Outlet tecnológico", "unidades":4, "precio":190, "dias":1}]}
]
const LIMITES := [690, 850, 1140]

static func obtener(nivel: int) -> Dictionary:
	var indice: int = clampi(nivel,1,3)-1
	var materiales: Array = []
	for i in range(indice+3):
		materiales.append(MATERIALES[i].duplicate(true))
	return {"presupuesto":LIMITES[indice],"materiales":materiales}

static func revisar(caso: Dictionary, elegidas: Dictionary) -> Dictionary:
	var problemas: Array[String] = []
	var total: int = 0
	var materiales: Array = caso["materiales"]
	for i in range(materiales.size()):
		var material: Dictionary = materiales[i]
		var opciones: Array = material["ofertas"]
		var opcion: int = int(elegidas.get(i,-1))
		if opcion < 0 or opcion >= opciones.size():
			problemas.append("Falta elegir: %s." % material["nombre"])
			continue
		var oferta: Dictionary = opciones[opcion]
		total += int(oferta["precio"])
		if int(oferta["unidades"]) < int(material["cantidad"]):
			problemas.append("%s: cantidad insuficiente." % material["nombre"])
		if int(oferta["dias"]) > int(material["plazo"]):
			problemas.append("%s: entrega fuera de plazo." % material["nombre"])
	if total > int(caso["presupuesto"]):
		problemas.append("Superas el presupuesto por $%d." % (total-int(caso["presupuesto"])))
	return {"total":total,"restante":int(caso["presupuesto"])-total,"problemas":problemas,"valido":problemas.is_empty()}
