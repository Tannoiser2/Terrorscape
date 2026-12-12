extends SceneTree
## Prova dei gesti con le dita sulla vista 3D:
## la rotazione segue le dita, due dita inclinano la vista, la plancia non salta quando si staccano le dita,
## il pizzico ingrandisce (la plancia non ha lo spostamento).
## godot --headless --path . -s tests/prova_tocco.gd

var errori := 0
var verifiche := 0
var n

func controlla(ok: bool, cosa: String) -> void:
	verifiche += 1
	print(("OK    " if ok else "ERRORE ") + cosa)
	if not ok:
		errori += 1

func invia(e: InputEvent) -> void:
	n._unhandled_input(e)

func tocca(i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	invia(e)

func trascina(i: int, da: Vector2, a: Vector2) -> void:
	# a piccoli passi, come le dita vere
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		invia(e)

## due dita che girano insieme attorno al loro centro (il punto medio resta fermo: niente spostamento)
func gira_due(c: Vector2, a: Vector2, b: Vector2, gradi: float) -> void:
	var passi := 10
	for k in passi:
		for coppia in [[0, a], [1, b]]:
			var e := InputEventScreenDrag.new()
			e.index = coppia[0]
			var p0 := ruota_intorno(c, coppia[1], gradi * k / passi)
			var p1 := ruota_intorno(c, coppia[1], gradi * (k + 1) / passi)
			e.position = p1
			e.relative = p1 - p0
			invia(e)

func ruota_intorno(c: Vector2, p: Vector2, gradi: float) -> Vector2:
	return c + (p - c).rotated(deg_to_rad(gradi))

func cam() -> Camera3D:
	return n.cam

## posizione sullo schermo (coordinate degli eventi) di un punto del mondo
func schermo(w: Vector3) -> Vector2:
	n._aggiorna_camera()
	return n.cam.unproject_position(w)

func stato() -> Transform3D:
	n._aggiorna_camera()
	return cam().global_transform

func _initialize() -> void:
	n = Plancia3D.new()
	root.add_child(n)
	await process_frame
	n._yaw = 10.0
	n._pitch = -60.0
	n._dist = 15.5
	n._aggiorna_camera()
	await process_frame
	await process_frame
	var c: Vector2 = schermo(n.perno.global_position)
	# ---------------------------------------------------------------- rotazione
	var terra: Vector3 = n.perno.global_position + Vector3(1.5, 0, 0.5)
	var s0 := schermo(terra)
	var a := c + Vector2(-150, 0)
	var b := c + Vector2(150, 0)
	tocca(0, a, true)
	tocca(1, b, true)
	gira_due(c, a, b, 20)
	var s1 := schermo(terra)
	var giro := (s0 - c).angle_to(s1 - c)
	controlla(giro > 0.05, "3D: la mappa gira nello stesso verso delle dita (%.1f gradi, dita +20)" % rad_to_deg(giro))
	# ---------------------------------------------------------------- niente salto
	tocca(0, ruota_intorno(c, a, 20), false)
	var prima := stato()
	var b2 := ruota_intorno(c, b, 20)
	trascina(1, b2, b2 + Vector2(-90, 120))
	await process_frame
	controlla(stato().origin.distance_to(prima.origin) < 0.001 and stato().basis.is_equal_approx(prima.basis), "3D: staccando un dito la mappa non salta")
	tocca(1, b2 + Vector2(-90, 120), false)
	# ---------------------------------------------------------------- un dito
	# la plancia non ha lo spostamento (resta centrata): un dito che trascina non cambia la vista
	var prima_sp := stato()
	var p0 := c + Vector2(30, 20)
	tocca(0, p0, true)
	trascina(0, p0, p0 + Vector2(120, -80))
	tocca(0, p0 + Vector2(120, -80), false)
	controlla(stato().origin.distance_to(prima_sp.origin) < 0.001, "3D: un dito che trascina non fa saltare la vista (la plancia non si sposta)")
	# ---------------------------------------------------------------- pizzico
	var d0 := stato().origin.distance_to(n.perno.global_position)
	tocca(0, c + Vector2(-100, 0), true)
	tocca(1, c + Vector2(100, 0), true)
	trascina(0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	tocca(0, c + Vector2(-160, 0), false)
	tocca(1, c + Vector2(100, 0), false)
	await process_frame
	var d1 := stato().origin.distance_to(n.perno.global_position)
	controlla(d1 < d0 * 0.9, "3D: il pizzico ingrandisce (distanza %.2f -> %.2f)" % [d0, d1])
	# ---------------------------------------------------------------- inclinazione
	var p_prima: float = n._pitch
	tocca(0, c + Vector2(-120, 100), true)
	tocca(1, c + Vector2(120, 100), true)
	trascina(0, c + Vector2(-120, 100), c + Vector2(-120, 0))
	trascina(1, c + Vector2(120, 100), c + Vector2(120, 0))
	tocca(0, c + Vector2(-120, 0), false)
	tocca(1, c + Vector2(120, 0), false)
	var p_dopo: float = n._pitch
	controlla(absf(p_dopo - p_prima) > 5.0, "3D: due dita che salgono insieme inclinano la vista (pitch %.2f -> %.2f)" % [p_prima, p_dopo])
	controlla(p_dopo > p_prima, "3D: dita che salgono = vista più radente")

	print("PROVA TOCCO: %d verifiche, " % verifiche, "tutto a posto" if errori == 0 else "%d errori" % errori)
	quit(1 if errori > 0 else 0)
