extends Control
## O biscoito clicável. A textura é gerada em pixels na inicialização,
## então o projeto não depende de PNG externo.
##
## O clique em si fica na cena principal: este nó só avisa onde foi
## o toque e faz a animação de apertar.

signal clicado(posicao_global: Vector2)

const _TAMANHO := 512

var _textura_normal: ImageTexture
var _textura_apertada: ImageTexture
var _apertado := false
var _tween: Tween


func _ready() -> void:
	custom_minimum_size = Vector2(320, 320)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_filter = Control.MOUSE_FILTER_STOP
	_textura_normal = _desenhar(false)
	_textura_apertada = _desenhar(true)
	resized.connect(_centralizar_pivo)
	_centralizar_pivo()
	pivot_offset = custom_minimum_size * 0.5


func _centralizar_pivo() -> void:
	if size.x > 0.0 and size.y > 0.0:
		pivot_offset = size * 0.5


func _has_point(ponto: Vector2) -> bool:
	# Cantos transparentes do retângulo não contam como clique.
	var raio := minf(size.x, size.y) * 0.46
	return ponto.distance_to(size * 0.5) <= raio


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		var botao := evento as InputEventMouseButton
		if botao.button_index == MOUSE_BUTTON_LEFT and botao.pressed:
			animar_apertar()
			clicado.emit(botao.global_position)
			accept_event()


func animar_apertar() -> void:
	_apertado = true
	queue_redraw()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2(0.92, 0.92), 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_soltar)


func _soltar() -> void:
	_apertado = false
	queue_redraw()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var textura: ImageTexture = _textura_apertada if _apertado else _textura_normal
	if textura == null:
		return
	draw_texture_rect(textura, Rect2(Vector2.ZERO, size), false)


func _desenhar(apertado: bool) -> ImageTexture:
	var img := Image.create(_TAMANHO, _TAMANHO, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var centro := Vector2(_TAMANHO * 0.5, _TAMANHO * 0.48)
	var raio := _TAMANHO * 0.40
	var massa := Color("#c9843c") if not apertado else Color("#b57230")
	_disco(img, centro + Vector2(0, raio * 0.16), raio * 0.92, Color(0, 0, 0, 0.38), 16.0)
	_corpo(img, centro, raio, massa, Color("#6e3c1c"), Color("#ffe0a8"))
	_gotas(img, centro, raio)
	_rosto(img, centro, raio, apertado)
	return ImageTexture.create_from_image(img)


func _corpo(
	img: Image,
	centro: Vector2,
	raio: float,
	massa: Color,
	borda: Color,
	luz: Color,
) -> void:
	var margem := int(raio + 8.0)
	var x0 := maxi(0, int(centro.x) - margem)
	var y0 := maxi(0, int(centro.y) - margem)
	var x1 := mini(img.get_width() - 1, int(centro.x) + margem)
	var y1 := mini(img.get_height() - 1, int(centro.y) + margem)
	var foco := centro + Vector2(-raio * 0.34, -raio * 0.38)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var delta := p - centro
			var angulo := atan2(delta.y, delta.x)
			var raio_local := raio + sin(angulo * 5.0) * raio * 0.022 + cos(angulo * 3.0) * raio * 0.01
			var distancia := delta.length()
			var cobertura := 1.0 - smoothstep(raio_local - 1.5, raio_local + 1.2, distancia)
			if cobertura <= 0.0:
				continue
			var na_borda := smoothstep(raio_local * 0.78, raio_local, distancia)
			var cor := massa.lerp(borda, na_borda * 0.9)
			var brilho := clampf(1.0 - p.distance_to(foco) / (raio * 0.62), 0.0, 1.0)
			cor = cor.lerp(luz, brilho * brilho * 0.62)
			cor.a = cobertura
			img.set_pixel(x, y, img.get_pixel(x, y).blend(cor))


func _gotas(img: Image, centro: Vector2, raio: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	var feitas := 0
	var tentativas := 0
	while feitas < 10 and tentativas < 40:
		tentativas += 1
		var angulo := rng.randf() * TAU
		var dist := rng.randf_range(raio * 0.34, raio * 0.74)
		var c := centro + Vector2(cos(angulo), sin(angulo)) * dist
		# Deixa o miolo livre para o rosto.
		if c.distance_to(centro) < raio * 0.42 and absf(c.y - centro.y) < raio * 0.34:
			continue
		var r := rng.randf_range(raio * 0.055, raio * 0.09)
		_disco(img, c, r, Color("#4a2814"), 1.2)
		_disco(img, c + Vector2(-r * 0.28, -r * 0.3), r * 0.32, Color("#6b3d22"), 0.8)
		feitas += 1


func _rosto(img: Image, centro: Vector2, raio: float, apertado: bool) -> void:
	var olho_y := centro.y - raio * 0.06
	var afastamento := raio * 0.28
	var raio_olho := raio * 0.105
	for sinal in [-1.0, 1.0]:
		var c := Vector2(centro.x + sinal * afastamento, olho_y)
		_disco(img, c, raio_olho, Color("#f6ecda"), 1.1)
		var pupila := c + Vector2(sinal * raio_olho * 0.12, raio_olho * (0.38 if apertado else 0.1))
		_disco(img, pupila, raio_olho * 0.46, Color("#2a140c"), 0.9)
		_disco(img, pupila + Vector2(-raio_olho * 0.18, -raio_olho * 0.2), raio_olho * 0.16, Color("#fff8ee"), 0.6)
	_disco(
		img,
		Vector2(centro.x - afastamento * 1.45, centro.y + raio * 0.16),
		raio * 0.075,
		Color(0.72, 0.32, 0.24, 0.38),
		2.0,
	)
	_disco(
		img,
		Vector2(centro.x + afastamento * 1.45, centro.y + raio * 0.16),
		raio * 0.075,
		Color(0.72, 0.32, 0.24, 0.38),
		2.0,
	)
	var boca := centro + Vector2(0, raio * 0.08)
	var raio_boca := raio * (0.32 if apertado else 0.38)
	var inicio := PI * (0.28 if apertado else 0.18)
	var fim := PI * (0.72 if apertado else 0.82)
	var passos := 42
	for i in passos:
		var t := float(i) / float(passos - 1)
		var angulo := lerpf(inicio, fim, t)
		var p := boca + Vector2(cos(angulo), sin(angulo)) * raio_boca
		_disco(img, p, raio * 0.032, Color("#5c2e18"), 0.9)


func _disco(img: Image, centro: Vector2, raio: float, cor: Color, suavidade: float) -> void:
	var alcance := int(ceil(raio + suavidade + 1.0))
	var x0 := maxi(0, int(floor(centro.x)) - alcance)
	var y0 := maxi(0, int(floor(centro.y)) - alcance)
	var x1 := mini(img.get_width() - 1, int(ceil(centro.x)) + alcance)
	var y1 := mini(img.get_height() - 1, int(ceil(centro.y)) + alcance)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var distancia := Vector2(x + 0.5, y + 0.5).distance_to(centro)
			var alfa := (1.0 - smoothstep(raio - suavidade, raio + suavidade, distancia)) * cor.a
			if alfa <= 0.004:
				continue
			var tinta := Color(cor.r, cor.g, cor.b, alfa)
			img.set_pixel(x, y, img.get_pixel(x, y).blend(tinta))
