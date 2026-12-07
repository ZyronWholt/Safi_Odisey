extends RefCounted
## Casos de caja didácticos. Todos los importes se expresan en pesos enteros.

static func obtener(nivel: int) -> Dictionary:
	var casos: Array[Dictionary] = [
		{
			"nombre": "Primer expediente", "codigo": "ADM-001", "saldo_inicial": 0,
			"introduccion": "La caja de la mañana tiene una diferencia. Reúne los tres comprobantes, identifica si entra o sale dinero y comprueba el libro mayor.",
			"documentos": [
				{"nombre":"Venta de desayunos", "valor":850, "libro":850, "clase":"ingreso", "detalle":"Ticket de caja: se recibió el pago de los desayunos vendidos."},
				{"nombre":"Compra de ingredientes", "valor":260, "libro":280, "clase":"gasto", "detalle":"Factura del proveedor: se pagaron los ingredientes para preparar los desayunos."},
				{"nombre":"Servicio de limpieza", "valor":120, "libro":120, "clase":"gasto", "detalle":"Recibo firmado: se pagó el servicio de limpieza de la cafetería."}
			]
		},
		{
			"nombre": "Registro alterado", "codigo": "ADM-028", "saldo_inicial": 0,
			"introduccion": "Un registro del turno completo no coincide con su comprobante. Examina cinco documentos y corrige el importe antes de cerrar la caja.",
			"documentos": [
				{"nombre":"Venta matutina", "valor":1500, "libro":1500, "clase":"ingreso", "detalle":"Reporte de caja: se cobraron las ventas realizadas durante la mañana."},
				{"nombre":"Materiales", "valor":450, "libro":450, "clase":"gasto", "detalle":"Factura pagada: compra de materiales de operación para el negocio."},
				{"nombre":"Electricidad", "valor":250, "libro":250, "clase":"gasto", "detalle":"Comprobante de pago: se liquidó el servicio de electricidad del local."},
				{"nombre":"Venta vespertina", "valor":800, "libro":800, "clase":"ingreso", "detalle":"Reporte de caja: dinero cobrado por las ventas de la tarde."},
				{"nombre":"Mercancía", "valor":300, "libro":350, "clase":"gasto", "detalle":"Factura del proveedor: el negocio pagó la reposición de mercancía."}
			]
		},
		{
			"nombre": "Cierre de auditoría", "codigo": "ADM-046", "saldo_inicial": 500,
			"introduccion": "La oficina comenzó con $500 en caja. Hay siete comprobantes y dos importes distintos a los originales. Corrige ambos y calcula el efectivo final.",
			"documentos": [
				{"nombre":"Ventas de cafetería", "valor":2000, "libro":2000, "clase":"ingreso", "detalle":"Corte de caja: se recibió el pago de alimentos vendidos."},
				{"nombre":"Insumos de cocina", "valor":650, "libro":560, "clase":"gasto", "detalle":"Factura pagada al proveedor por insumos para la cocina."},
				{"nombre":"Servicio de mantenimiento", "valor":420, "libro":420, "clase":"gasto", "detalle":"Recibo de pago por reparar el refrigerador del negocio."},
				{"nombre":"Ventas del evento", "valor":1450, "libro":1540, "clase":"ingreso", "detalle":"Reporte de cobro: alimentos vendidos durante el evento escolar."},
				{"nombre":"Transporte de mercancía", "valor":180, "libro":180, "clase":"gasto", "detalle":"Recibo del transportista: se pagó el traslado de los productos."},
				{"nombre":"Venta de bebidas", "valor":300, "libro":300, "clase":"ingreso", "detalle":"Ticket de caja: dinero recibido por las bebidas vendidas."},
				{"nombre":"Material de limpieza", "valor":250, "libro":250, "clase":"gasto", "detalle":"Factura pagada por jabón, bolsas y otros materiales de limpieza."}
			]
		}
	]
	return casos[clampi(nivel, 1, 3) - 1].duplicate(true)

static func totales(caso: Dictionary) -> Dictionary:
	var ingresos: int = 0
	var gastos: int = 0
	var diferencias: Array[int] = []
	var documentos: Array = caso.get("documentos", [])
	for i in range(documentos.size()):
		var d: Dictionary = documentos[i]
		if str(d["clase"]) == "ingreso":
			ingresos += int(d["valor"])
		else:
			gastos += int(d["valor"])
		if int(d["valor"]) != int(d["libro"]):
			diferencias.append(i)
	return {"ingresos":ingresos, "gastos":gastos, "saldo":int(caso.get("saldo_inicial",0)) + ingresos - gastos, "diferencias":diferencias}
