class_name Estilo
extends RefCounted
## Cores e StyleBoxes compartilhados. Tudo é desenhado com nós nativos,
## então não há textura solta para faltar.

const COR_TEXTO := Color("#fff4e0")
const COR_SUAVE := Color("#d7c3a6")
const COR_OURO := Color("#ffd56a")
const COR_POSITIVO := Color("#b6e38a")
const COR_PERIGO := Color("#e07a6a")
const COR_TINTA := Color("#2a160c")

static var _fontes := {}


static func fonte(peso: int = 400) -> Font:
	if _fontes.has(peso):
		return _fontes[peso]
	var sistema := SystemFont.new()
	sistema.font_names = PackedStringArray(["Source Sans 3", "Noto Sans", "DejaVu Sans"])
	sistema.font_weight = peso
	sistema.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sistema.hinting = TextServer.HINTING_LIGHT
	_fontes[peso] = sistema
	return sistema


static func criar_tema() -> Theme:
	var tema := Theme.new()
	tema.default_font = fonte(460)
	tema.default_font_size = 16
	return tema


static func rotulo(texto: String, tamanho: int, cor: Color, peso: int = 460) -> Label:
	var item := Label.new()
	item.text = texto
	item.add_theme_font_override("font", fonte(peso))
	item.add_theme_font_size_override("font_size", tamanho)
	item.add_theme_color_override("font_color", cor)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


static func textura_fundo() -> Texture2D:
	var img := Image.create(4, 256, false, Image.FORMAT_RGBA8)
	var topo := Color("#3c2418")
	var base := Color("#120c08")
	for y in 256:
		var t := float(y) / 255.0
		var cor := topo.lerp(base, t)
		for x in 4:
			img.set_pixel(x, y, cor)
	return ImageTexture.create_from_image(img)


static func painel_loja() -> StyleBoxFlat:
	var caixa := _caixa(Color("#2a1810"), 18)
	_margem(caixa, 16, 16, 14, 14)
	caixa.shadow_color = Color(0, 0, 0, 0.35)
	caixa.shadow_size = 14
	caixa.shadow_offset = Vector2(0, 6)
	return caixa


static func painel_linha() -> StyleBoxFlat:
	var caixa := _caixa(Color("#3d2618"), 12)
	_margem(caixa, 10, 10, 6, 6)
	_borda(caixa, Color("#6a4932"), 1)
	return caixa


static func estilizar_botao_compra(botao: Button) -> void:
	botao.add_theme_font_override("font", fonte(700))
	botao.add_theme_font_size_override("font_size", 15)
	botao.add_theme_color_override("font_color", COR_TINTA)
	botao.add_theme_color_override("font_hover_color", COR_TINTA)
	botao.add_theme_color_override("font_pressed_color", COR_TINTA)
	botao.add_theme_color_override("font_disabled_color", Color("#a89888"))
	botao.add_theme_stylebox_override("normal", _botao(Color("#f0b429")))
	botao.add_theme_stylebox_override("hover", _botao(Color("#ffd56a")))
	botao.add_theme_stylebox_override("pressed", _botao(Color("#d4941f")))
	botao.add_theme_stylebox_override("disabled", _botao(Color("#4a382c")))
	botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func estilizar_botao_zerar(botao: Button) -> void:
	botao.add_theme_font_override("font", fonte(700))
	botao.add_theme_font_size_override("font_size", 15)
	botao.add_theme_color_override("font_color", Color("#ffd0c8"))
	botao.add_theme_color_override("font_hover_color", Color("#fff4e0"))
	botao.add_theme_color_override("font_pressed_color", Color("#fff4e0"))
	var normal := _caixa(Color("#3a1c18"), 10)
	_borda(normal, Color("#c46a5a"), 2)
	_margem(normal, 16, 16, 8, 8)
	var hover := _caixa(Color("#542420"), 10)
	_borda(hover, Color("#e07a6a"), 2)
	_margem(hover, 16, 16, 8, 8)
	var pressed := _caixa(Color("#2a1210"), 10)
	_borda(pressed, Color("#a85048"), 2)
	_margem(pressed, 16, 16, 8, 8)
	botao.add_theme_stylebox_override("normal", normal)
	botao.add_theme_stylebox_override("hover", hover)
	botao.add_theme_stylebox_override("pressed", pressed)
	botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func circulo(cor: Color, tamanho: int) -> StyleBoxFlat:
	var caixa := _caixa(cor, tamanho / 2)
	_margem(caixa, 0, 0, 0, 0)
	return caixa


static func _botao(cor: Color) -> StyleBoxFlat:
	var caixa := _caixa(cor, 10)
	_margem(caixa, 10, 10, 6, 6)
	return caixa


static func _caixa(cor: Color, raio: int) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = cor
	caixa.corner_radius_top_left = raio
	caixa.corner_radius_top_right = raio
	caixa.corner_radius_bottom_right = raio
	caixa.corner_radius_bottom_left = raio
	return caixa


static func _margem(caixa: StyleBoxFlat, esquerda: int, direita: int, cima: int, baixo: int) -> void:
	caixa.content_margin_left = esquerda
	caixa.content_margin_right = direita
	caixa.content_margin_top = cima
	caixa.content_margin_bottom = baixo


static func _borda(caixa: StyleBoxFlat, cor: Color, largura: int) -> void:
	caixa.border_color = cor
	caixa.border_width_left = largura
	caixa.border_width_top = largura
	caixa.border_width_right = largura
	caixa.border_width_bottom = largura
