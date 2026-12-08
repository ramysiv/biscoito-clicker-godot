extends Control
## Cena única do protótipo. Monta o layout, liga os sinais do
## EstadoDoJogo e desenha o "+N" que sobe a cada clique.
##
## BISCOITO_CAPTURA=/caminho/tela.png roda uma partida curta e grava
## um PNG da viewport. Serve para conferir o visual sem abrir o editor.
## Nesse modo o save fica desligado.

const _TEXTO_RODAPE := "O progresso é salvo a cada 5 segundos e ao fechar o jogo."

var _rotulo_total: Label
var _rotulo_unidade: Label
var _rotulo_clique: Label
var _rotulo_segundo: Label
var _rodape: Label
var _biscoito
var _camada: Control
var _divisao: HSplitContainer
var _scroll: ScrollContainer
var _lista: VBoxContainer
var _dialogo: ConfirmationDialog
var _aviso: Tween


func _ready() -> void:
	if OS.get_environment("BISCOITO_CAPTURA") != "":
		EstadoDoJogo.salvar_habilitado = false
	theme = Estilo.criar_tema()
	_construir()
	_ligar_sinais()
	_atualizar_contadores()
	_divisao.resized.connect(_ajustar_divisao_inicial)
	if OS.get_environment("BISCOITO_CAPTURA") != "":
		_capturar()


func _construir() -> void:
	var fundo := TextureRect.new()
	fundo.name = "Fundo"
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.texture = Estilo.textura_fundo()
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.name = "Margem"
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", 20)
	margem.add_theme_constant_override("margin_bottom", 16)
	add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margem.add_child(coluna)

	coluna.add_child(_cabecalho())
	coluna.add_child(_miolo())
	coluna.add_child(_rodape_node())

	_camada = Control.new()
	_camada.name = "Feedback"
	_camada.set_anchors_preset(Control.PRESET_FULL_RECT)
	_camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_camada)

	_dialogo = ConfirmationDialog.new()
	_dialogo.name = "DialogoZerar"
	_dialogo.title = "Zerar progresso"
	_dialogo.dialog_text = (
		"Apagar todos os biscoitos e melhorias?\nEsta ação não pode ser desfeita."
	)
	_dialogo.ok_button_text = "Zerar tudo"
	_dialogo.cancel_button_text = "Cancelar"
	_dialogo.min_size = Vector2i(480, 160)
	add_child(_dialogo)


func _cabecalho() -> Control:
	var faixa := HBoxContainer.new()
	faixa.name = "Cabecalho"
	faixa.add_theme_constant_override("separation", 16)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 0)
	textos.add_child(Estilo.rotulo("Biscoito Clicker", 32, Estilo.COR_OURO, 700))
	textos.add_child(
		Estilo.rotulo(
			"Clique no biscoito. Compre ajudantes. Asse sem parar.",
			16,
			Estilo.COR_SUAVE,
			400,
		)
	)
	faixa.add_child(textos)

	var zerar := Button.new()
	zerar.name = "BotaoZerar"
	zerar.text = "Zerar"
	zerar.focus_mode = Control.FOCUS_NONE
	zerar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Estilo.estilizar_botao_zerar(zerar)
	zerar.pressed.connect(func() -> void: _dialogo.popup_centered(Vector2i(520, 200)))
	faixa.add_child(zerar)
	return faixa


func _miolo() -> Control:
	_divisao = HSplitContainer.new()
	_divisao.name = "Miolo"
	_divisao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_divisao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_divisao.add_child(_painel_biscoito())
	_divisao.add_child(_loja())
	return _divisao


func _painel_biscoito() -> Control:
	var coluna := VBoxContainer.new()
	coluna.name = "PainelBiscoito"
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 2)

	_rotulo_total = Estilo.rotulo("0", 72, Estilo.COR_OURO, 700)
	_rotulo_total.name = "Contador"
	_rotulo_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(_rotulo_total)

	_rotulo_unidade = Estilo.rotulo("biscoitos", 22, Estilo.COR_TEXTO, 600)
	_rotulo_unidade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_rotulo_unidade)

	var centro_taxas := CenterContainer.new()
	var taxas := HBoxContainer.new()
	taxas.add_theme_constant_override("separation", 28)
	_rotulo_clique = Estilo.rotulo("por clique: 1", 18, Estilo.COR_SUAVE, 600)
	_rotulo_segundo = Estilo.rotulo("por segundo: 0", 18, Estilo.COR_SUAVE, 600)
	taxas.add_child(_rotulo_clique)
	taxas.add_child(_rotulo_segundo)
	centro_taxas.add_child(taxas)
	coluna.add_child(centro_taxas)

	var centro := CenterContainer.new()
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_biscoito = preload("res://scripts/biscoito.gd").new()
	_biscoito.name = "Biscoito"
	centro.add_child(_biscoito)
	coluna.add_child(centro)
	return coluna


func _loja() -> Control:
	var painel := PanelContainer.new()
	painel.name = "Loja"
	painel.custom_minimum_size = Vector2(440, 0)
	painel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel.add_theme_stylebox_override("panel", Estilo.painel_loja())

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	coluna.add_child(Estilo.rotulo("Melhorias", 24, Estilo.COR_OURO, 700))
	var dica := Estilo.rotulo("Cada compra aumenta o preço em 15%.", 14, Estilo.COR_SUAVE, 400)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	coluna.add_child(dica)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(_scroll)

	_lista = VBoxContainer.new()
	_lista.name = "Lista"
	# Sem EXPAND: dentro do ScrollContainer isso estoura a largura
	# até centenas de milhares de pixels e empurra os botões para fora.
	_lista.size_flags_horizontal = Control.SIZE_FILL
	_lista.add_theme_constant_override("separation", 6)
	_scroll.add_child(_lista)
	var script_linha := preload("res://scripts/linha_melhoria.gd")
	for item in CatalogoMelhorias.ITENS:
		var linha = script_linha.new()
		linha.configurar(str(item["id"]))
		_lista.add_child(linha)
	return painel


func _rodape_node() -> Control:
	_rodape = Estilo.rotulo(_TEXTO_RODAPE, 14, Estilo.COR_SUAVE, 400)
	_rodape.name = "Rodape"
	return _rodape


func _ligar_sinais() -> void:
	EstadoDoJogo.biscoitos_mudaram.connect(_atualizar_contadores)
	EstadoDoJogo.melhorias_mudaram.connect(_atualizar_contadores)
	EstadoDoJogo.salvou.connect(_ao_salvar)
	_biscoito.clicado.connect(_ao_clicar_biscoito)
	_dialogo.confirmed.connect(func() -> void: EstadoDoJogo.zerar())


func _ajustar_divisao_inicial() -> void:
	if _divisao == null:
		return
	var largura := _divisao.size.x
	var limite := get_viewport_rect().size.x
	# Ignora o primeiro resize “infinito” antes do layout assentar.
	if largura < 200.0 or largura > limite + 4.0:
		return
	_ajustar_divisao()
	if _divisao.resized.is_connected(_ajustar_divisao_inicial):
		_divisao.resized.disconnect(_ajustar_divisao_inicial)


func _ajustar_divisao() -> void:
	if _divisao == null or _divisao.size.x <= 0.0:
		return
	# A loja fica com ~460 px; o biscoito fica com o resto.
	_divisao.split_offset = maxi(520, int(_divisao.size.x) - 460)


func _atualizar_contadores() -> void:
	var saldo := EstadoDoJogo.biscoitos
	_rotulo_total.text = FormatoNumero.formatar(saldo)
	_rotulo_total.tooltip_text = "Saldo exato: %.2f" % saldo
	if saldo >= 0.0 and absf(saldo - 1.0) < 0.05:
		_rotulo_unidade.text = "biscoito"
	else:
		_rotulo_unidade.text = "biscoitos"
	_rotulo_clique.text = "por clique: %s" % FormatoNumero.formatar(EstadoDoJogo.poder_clique)
	_rotulo_segundo.text = "por segundo: %s" % FormatoNumero.formatar(EstadoDoJogo.biscoitos_por_segundo)


func _unhandled_input(evento: InputEvent) -> void:
	if _dialogo != null and _dialogo.visible:
		return
	if evento is InputEventKey and evento.pressed:
		var tecla := evento as InputEventKey
		if tecla.keycode == KEY_SPACE or tecla.keycode == KEY_ENTER or tecla.keycode == KEY_KP_ENTER:
			_registrar_clique(_biscoito.get_global_rect().get_center())
			_biscoito.animar_apertar()
			get_viewport().set_input_as_handled()


func _ao_clicar_biscoito(posicao_global: Vector2) -> void:
	_registrar_clique(posicao_global)


func _registrar_clique(posicao_global: Vector2) -> void:
	var ganho := EstadoDoJogo.clicar()
	_soltar_flutuante(posicao_global, ganho)


func _soltar_flutuante(posicao_global: Vector2, ganho: float) -> void:
	var rotulo := Label.new()
	rotulo.text = "+%s" % FormatoNumero.formatar(ganho)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_override("font", Estilo.fonte(700))
	rotulo.add_theme_font_size_override("font_size", 32)
	rotulo.add_theme_color_override("font_color", Estilo.COR_OURO)
	rotulo.add_theme_color_override("font_outline_color", Color("#2a140c"))
	rotulo.add_theme_constant_override("outline_size", 12)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.custom_minimum_size = Vector2(180, 48)
	rotulo.position = posicao_global - _camada.global_position
	rotulo.position += Vector2(randf_range(-54.0, 18.0) - 70.0, -40.0)
	_camada.add_child(rotulo)

	var destino_y := rotulo.position.y - 110.0
	var subir := rotulo.create_tween()
	subir.tween_property(rotulo, "position:y", destino_y, 0.8) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var sumir := rotulo.create_tween()
	sumir.tween_interval(0.32)
	sumir.tween_property(rotulo, "modulate:a", 0.0, 0.48)
	sumir.tween_callback(rotulo.queue_free)


func _ao_salvar(sucesso: bool) -> void:
	if _aviso != null and _aviso.is_valid():
		_aviso.kill()
	if sucesso:
		_rodape.text = "Progresso salvo."
		_rodape.add_theme_color_override("font_color", Estilo.COR_POSITIVO)
		_aviso = create_tween()
		_aviso.tween_interval(2.0)
		_aviso.tween_callback(_restaurar_rodape)
	else:
		_rodape.text = "Não foi possível salvar o progresso."
		_rodape.add_theme_color_override("font_color", Estilo.COR_PERIGO)


func _restaurar_rodape() -> void:
	_rodape.text = _TEXTO_RODAPE
	_rodape.add_theme_color_override("font_color", Estilo.COR_SUAVE)


func _capturar() -> void:
	var destino := OS.get_environment("BISCOITO_CAPTURA")
	await get_tree().process_frame
	# Sem a barra da janela, o PNG sai nos 1280×720 do projeto.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await get_tree().process_frame
	await get_tree().process_frame
	_ajustar_divisao()
	EstadoDoJogo.zerar()
	_comprar_varias("ponteiro", 4)
	_comprar_varias("vovo", 2)
	_comprar_varias("fazenda", 1)
	while EstadoDoJogo.biscoitos < 1200.0:
		EstadoDoJogo.clicar()
	_registrar_clique(_biscoito.get_global_rect().get_center())
	_biscoito.animar_apertar()
	await get_tree().create_timer(0.28).timeout
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	if imagem == null or imagem.is_empty():
		push_error("Viewport sem imagem para a captura.")
		get_tree().quit(1)
		return
	var erro := imagem.save_png(destino)
	if erro != OK:
		push_error("Falha ao salvar captura em %s (%s)" % [destino, error_string(erro)])
		get_tree().quit(1)
		return
	print("CAPTURA_OK ", destino, " ", imagem.get_width(), "x", imagem.get_height())
	get_tree().quit(0)


func _comprar_varias(id: String, vezes: int) -> void:
	for _passo in vezes:
		var custo := float(EstadoDoJogo.custo_atual(id))
		var guardiao := 0
		while not EstadoDoJogo.pode_comprar(id):
			EstadoDoJogo.clicar()
			guardiao += 1
			if guardiao > 100000:
				push_error("Captura travou ao juntar biscoitos para %s" % id)
				return
		if not EstadoDoJogo.comprar(id):
			push_error("Captura não conseguiu comprar %s (custo %s)" % [id, custo])
			return
