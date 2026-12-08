extends PanelContainer
## Uma carta da loja. O texto nasce do catálogo e o preço acompanha
## os sinais do EstadoDoJogo — a carta não guarda saldo próprio.

var id := ""

var _efeito: Label
var _possui: Label
var _botao: Button


func configurar(melhoria_id: String) -> void:
	id = melhoria_id
	name = "Melhoria_%s" % id
	_montar()
	if not EstadoDoJogo.biscoitos_mudaram.is_connected(atualizar):
		EstadoDoJogo.biscoitos_mudaram.connect(atualizar)
		EstadoDoJogo.melhorias_mudaram.connect(atualizar)
	atualizar()


func _montar() -> void:
	var item := CatalogoMelhorias.obter(id)
	add_theme_stylebox_override("panel", Estilo.painel_linha())
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var caixa := HBoxContainer.new()
	caixa.add_theme_constant_override("separation", 12)
	add_child(caixa)

	caixa.add_child(_icone(item))

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.custom_minimum_size.x = 150
	textos.add_theme_constant_override("separation", 1)
	caixa.add_child(textos)

	var nome := Estilo.rotulo(str(item["nome"]), 18, Estilo.COR_TEXTO, 700)
	# O sabor fica na dica do botão. Na carta, três linhas cabem
	# as cinco melhorias em 1280×720 sem cortar a última.
	_efeito = Estilo.rotulo("", 15, Estilo.COR_OURO, 700)
	_possui = Estilo.rotulo("", 14, Estilo.COR_SUAVE, 400)
	textos.add_child(nome)
	textos.add_child(_efeito)
	textos.add_child(_possui)

	_botao = Button.new()
	_botao.name = "Comprar"
	_botao.custom_minimum_size = Vector2(124, 40)
	_botao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_botao.focus_mode = Control.FOCUS_NONE
	_botao.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_botao.pressed.connect(_comprar)
	Estilo.estilizar_botao_compra(_botao)
	caixa.add_child(_botao)


func _icone(item: Dictionary) -> Control:
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(44, 44)
	painel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	painel.add_theme_stylebox_override("panel", Estilo.circulo(Color("#%s" % str(item["cor"])), 44))
	var centro := CenterContainer.new()
	var letra := Estilo.rotulo(str(item["sigla"]), 16, Estilo.COR_TINTA, 700)
	centro.add_child(letra)
	painel.add_child(centro)
	return painel


func atualizar() -> void:
	var item := CatalogoMelhorias.obter(id)
	if item.is_empty():
		return
	var qtd := EstadoDoJogo.quantidade(id)
	var custo := EstadoDoJogo.custo_atual(id)
	_efeito.text = CatalogoMelhorias.descrever_efeito(item)
	_possui.text = _texto_posse(item, qtd)
	_possui.add_theme_color_override(
		"font_color",
		Estilo.COR_SUAVE if qtd == 0 else Estilo.COR_POSITIVO,
	)
	_botao.text = "Comprar %s" % FormatoNumero.formatar(float(custo))
	_botao.disabled = not EstadoDoJogo.pode_comprar(id)
	_botao.tooltip_text = "%s\nCusto exato: %d\nteto(%s × 1,15 ^ %d)" % [
		str(item["sabor"]),
		custo,
		FormatoNumero.formatar(float(item["custo_base"])),
		qtd,
	]


func _texto_posse(item: Dictionary, qtd: int) -> String:
	if qtd <= 0:
		return "Possui: 0"
	var soma := FormatoNumero.formatar(float(item["valor"]) * float(qtd))
	if str(item["tipo"]) == CatalogoMelhorias.TIPO_CLIQUE:
		return "Possui: %d  ·  soma +%s/clique" % [qtd, soma]
	return "Possui: %d  ·  soma +%s/s" % [qtd, soma]


func _comprar() -> void:
	EstadoDoJogo.comprar(id)
