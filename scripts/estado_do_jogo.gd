extends Node
## Estado global da partida. Autoload: EstadoDoJogo.
##
## A interface não guarda saldo. Ela chama clicar/comprar/zerar e
## escuta os sinais para se redesenhar.
##
## poder_clique e biscoitos_por_segundo não vão para o save: os dois
## são recalculados a partir de `comprados` e do catálogo. Assim um
## JSON editado à mão não deixa o bônus fora de sincronia com a loja.

signal biscoitos_mudaram
signal melhorias_mudaram
signal salvou(sucesso: bool)

const INTERVALO_AUTOSAVE := 5.0
const PODER_CLIQUE_BASE := 1.0
const VERSAO_SAVE := 1

var caminho_save := "user://save.json"
## A captura de tela desliga isto para não gravar a partida de demonstração
## por cima de um save de verdade.
var salvar_habilitado := true

var biscoitos := 0.0
var poder_clique := PODER_CLIQUE_BASE
var biscoitos_por_segundo := 0.0
var comprados := {}
var tempo_jogado := 0.0

var _pronto := false


func _ready() -> void:
	carregar()
	var timer := Timer.new()
	timer.name = "Autosave"
	timer.wait_time = INTERVALO_AUTOSAVE
	timer.timeout.connect(salvar)
	add_child(timer)
	timer.start()
	_pronto = true


func _process(delta: float) -> void:
	avancar(delta)


func _exit_tree() -> void:
	# Vale para o botão de fechar, para get_tree().quit() e para --quit.
	if _pronto:
		salvar()


func avancar(delta: float) -> void:
	if delta < 0.0:
		return
	tempo_jogado += delta
	if biscoitos_por_segundo <= 0.0:
		return
	biscoitos += biscoitos_por_segundo * delta
	biscoitos_mudaram.emit()


func clicar() -> float:
	var ganho := poder_clique
	biscoitos += ganho
	biscoitos_mudaram.emit()
	return ganho


func quantidade(id: String) -> int:
	return int(comprados.get(id, 0))


func custo_atual(id: String) -> int:
	var item := CatalogoMelhorias.obter(id)
	if item.is_empty():
		return 0
	return CatalogoMelhorias.calcular_custo(float(item["custo_base"]), quantidade(id))


func pode_comprar(id: String) -> bool:
	if not CatalogoMelhorias.existe(id):
		return false
	var custo := float(custo_atual(id))
	# Compara com o número que o placar mostra, não com o float cru,
	# para o botão não ficar morto em cima de um preço que já aparece.
	var visivel := FormatoNumero.arredondar_visivel(biscoitos)
	return visivel + 0.000001 >= custo


func comprar(id: String) -> bool:
	if not pode_comprar(id):
		return false
	var custo := float(custo_atual(id))
	biscoitos = maxf(0.0, biscoitos - custo)
	var nova := quantidade(id) + 1
	comprados[id] = mini(nova, CatalogoMelhorias.LIMITE_COMPRAS)
	recalcular()
	biscoitos_mudaram.emit()
	melhorias_mudaram.emit()
	return true


func recalcular() -> void:
	poder_clique = PODER_CLIQUE_BASE
	biscoitos_por_segundo = 0.0
	for item in CatalogoMelhorias.ITENS:
		var id := str(item["id"])
		var qtd := quantidade(id)
		if qtd <= 0:
			continue
		var bonus := float(item["valor"]) * float(qtd)
		if str(item["tipo"]) == CatalogoMelhorias.TIPO_CLIQUE:
			poder_clique += bonus
		else:
			biscoitos_por_segundo += bonus


func zerar() -> void:
	biscoitos = 0.0
	comprados = {}
	tempo_jogado = 0.0
	recalcular()
	salvar()
	biscoitos_mudaram.emit()
	melhorias_mudaram.emit()


func salvar() -> bool:
	if not salvar_habilitado:
		return false
	var dados := {
		"versao": VERSAO_SAVE,
		"biscoitos": biscoitos,
		"comprados": comprados.duplicate(),
		"tempo_jogado": tempo_jogado,
	}
	var arquivo := FileAccess.open(caminho_save, FileAccess.WRITE)
	if arquivo == null:
		push_warning(
			"Não foi possível salvar em %s (%s)"
			% [caminho_save, error_string(FileAccess.get_open_error())]
		)
		salvou.emit(false)
		return false
	arquivo.store_string(JSON.stringify(dados, "\t", true, true) + "\n")
	arquivo.close()
	salvou.emit(true)
	return true


func carregar() -> void:
	if not FileAccess.file_exists(caminho_save):
		recalcular()
		return
	var arquivo := FileAccess.open(caminho_save, FileAccess.READ)
	if arquivo == null:
		push_warning("Não foi possível ler o save. A partida começa do zero.")
		recalcular()
		return
	var texto := arquivo.get_as_text()
	arquivo.close()
	var dados = JSON.parse_string(texto)
	if typeof(dados) != TYPE_DICTIONARY:
		push_warning("Save inválido. O arquivo foi arquivado e a partida recomeça.")
		_arquivar_corrompido()
		_limpar_memoria()
		return
	biscoitos = _para_float_nao_negativo(dados.get("biscoitos", 0.0))
	tempo_jogado = _para_float_nao_negativo(dados.get("tempo_jogado", 0.0))
	comprados = {}
	var salvos = dados.get("comprados", {})
	if typeof(salvos) == TYPE_DICTIONARY:
		for id in salvos.keys():
			var chave := str(id)
			if not CatalogoMelhorias.existe(chave):
				continue
			var qtd := mini(_para_int_nao_negativo(salvos[id]), CatalogoMelhorias.LIMITE_COMPRAS)
			if qtd > 0:
				comprados[chave] = qtd
	recalcular()


func _limpar_memoria() -> void:
	biscoitos = 0.0
	comprados = {}
	tempo_jogado = 0.0
	recalcular()


func _arquivar_corrompido() -> void:
	var origem := ProjectSettings.globalize_path(caminho_save)
	var destino := origem + ".corrompido"
	if FileAccess.file_exists(destino):
		DirAccess.remove_absolute(destino)
	var erro := DirAccess.rename_absolute(origem, destino)
	if erro != OK:
		push_warning("Não arquivei o save corrompido: %s" % error_string(erro))


func _para_float_nao_negativo(valor) -> float:
	var tipo := typeof(valor)
	if tipo != TYPE_FLOAT and tipo != TYPE_INT:
		return 0.0
	var numero := float(valor)
	if not is_finite(numero):
		return 0.0
	return maxf(0.0, numero)


func _para_int_nao_negativo(valor) -> int:
	var tipo := typeof(valor)
	if tipo != TYPE_FLOAT and tipo != TYPE_INT:
		return 0
	var numero := float(valor)
	if not is_finite(numero):
		return 0
	return maxi(0, int(numero))
