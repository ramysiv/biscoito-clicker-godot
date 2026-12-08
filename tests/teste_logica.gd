extends SceneTree
## Checagens da fórmula de preço, do placar e do save.
## Não sobe a cena. Rode com:
##   godot --headless --path . --script res://tests/teste_logica.gd

const _Formato = preload("res://scripts/formato_numero.gd")
const _Catalogo = preload("res://scripts/catalogo_melhorias.gd")
const _Estado = preload("res://scripts/estado_do_jogo.gd")

var _falhas: Array[String] = []
var _checagens := 0
var _caminho := "user://teste_logica.json"
var _instancias: Array = []


func _initialize() -> void:
	_testar_formato()
	_testar_custos()
	_testar_estado()
	for instancia in _instancias:
		if is_instance_valid(instancia):
			instancia.free()
	_limpar_arquivos()
	if _falhas.is_empty():
		print("OK %d checagens" % _checagens)
		quit(0)
	else:
		for falha in _falhas:
			push_error(falha)
			print("FALHA: ", falha)
		print("%d falha(s) em %d checagens" % [_falhas.size(), _checagens])
		quit(1)


func _esperar(condicao: bool, mensagem: String) -> void:
	_checagens += 1
	if not condicao:
		_falhas.append(mensagem)


func _testar_formato() -> void:
	_esperar(_Formato.formatar(0.0) == "0", "0 deveria ser 0, veio %s" % _Formato.formatar(0.0))
	_esperar(_Formato.formatar(1.0) == "1", "1")
	_esperar(_Formato.formatar(0.5) == "0.5", "0.5 veio %s" % _Formato.formatar(0.5))
	_esperar(_Formato.formatar(0.05) == "0.05", "0.05 veio %s" % _Formato.formatar(0.05))
	_esperar(_Formato.formatar(12.0) == "12", "12")
	_esperar(_Formato.formatar(12.5) == "12.5", "12.5 veio %s" % _Formato.formatar(12.5))
	_esperar(_Formato.formatar(999.0) == "999", "999")
	_esperar(_Formato.formatar(1000.0) == "1K", "1000 veio %s" % _Formato.formatar(1000.0))
	_esperar(_Formato.formatar(1200.0) == "1.2K", "1200 veio %s" % _Formato.formatar(1200.0))
	_esperar(_Formato.formatar(1500.0) == "1.5K", "1500 veio %s" % _Formato.formatar(1500.0))
	_esperar(_Formato.formatar(1000000.0) == "1M", "1e6 veio %s" % _Formato.formatar(1000000.0))
	_esperar(_Formato.formatar(3400000.0) == "3.4M", "3.4M veio %s" % _Formato.formatar(3400000.0))
	_esperar(_Formato.formatar(1500000000.0) == "1.5B", "1.5B veio %s" % _Formato.formatar(1500000000.0))
	_esperar(_Formato.formatar(-1200.0) == "-1.2K", "negativo")
	_esperar(is_equal_approx(_Formato.arredondar_visivel(17.96), 18.0), "17.96 visível")
	_esperar(is_equal_approx(_Formato.arredondar_visivel(17.94), 17.9), "17.94 visível")


func _testar_custos() -> void:
	# teto(15 × 1.15 ^ n) para n = 0..5
	var ponteiro := [15, 18, 20, 23, 27, 31]
	for n in ponteiro.size():
		var custo := _Catalogo.calcular_custo(15.0, n)
		_esperar(custo == ponteiro[n], "ponteiro n=%d esperava %d, veio %d" % [n, ponteiro[n], custo])
	_esperar(_Catalogo.calcular_custo(100.0, 0) == 100, "vovo base")
	_esperar(_Catalogo.calcular_custo(100.0, 1) == 115, "vovo 1")
	_esperar(_Catalogo.calcular_custo(100.0, 2) == 133, "vovo 2 veio %d" % _Catalogo.calcular_custo(100.0, 2))
	var anterior := 0
	for n in 12:
		var custo := _Catalogo.calcular_custo(12000.0, n)
		_esperar(custo > anterior, "custo da mina não cresce em %d" % n)
		anterior = custo
	_esperar(_Catalogo.existe("ponteiro"), "catálogo tem ponteiro")
	_esperar(not _Catalogo.existe("inexistente"), "id desconhecido")
	_esperar(
		_Catalogo.descrever_efeito(_Catalogo.obter("ponteiro")) == "+1 por clique",
		"efeito do ponteiro",
	)
	_esperar(
		_Catalogo.descrever_efeito(_Catalogo.obter("fazenda")) == "+8 por segundo",
		"efeito da fazenda",
	)


func _testar_estado() -> void:
	_limpar_arquivos()
	var estado = _novo_estado()
	_esperar(is_equal_approx(estado.poder_clique, 1.0), "clique base 1")
	_esperar(is_equal_approx(estado.biscoitos_por_segundo, 0.0), "cps base 0")
	_esperar(estado.custo_atual("ponteiro") == 15, "primeiro ponteiro custa 15")
	_esperar(not estado.pode_comprar("ponteiro"), "sem saldo não compra")
	_esperar(not estado.comprar("ponteiro"), "comprar sem saldo falha")
	_esperar(estado.quantidade("ponteiro") == 0, "quantidade segue 0")

	estado.biscoitos = 15.0
	_esperar(estado.comprar("ponteiro"), "compra o primeiro ponteiro")
	_esperar(is_equal_approx(estado.biscoitos, 0.0), "gastou os 15")
	_esperar(estado.quantidade("ponteiro") == 1, "possui 1")
	_esperar(is_equal_approx(estado.poder_clique, 2.0), "clique foi para 2")
	_esperar(is_equal_approx(estado.biscoitos_por_segundo, 0.0), "ponteiro não dá cps")
	_esperar(estado.custo_atual("ponteiro") == 18, "segundo ponteiro custa 18")
	_esperar(not estado.comprar("ponteiro"), "não compra o segundo sem 18")

	estado.biscoitos = 17.96
	_esperar(estado.pode_comprar("ponteiro"), "17.96 aparece como 18 e pode comprar")
	estado.biscoitos = 17.9
	_esperar(not estado.pode_comprar("ponteiro"), "17.9 não paga 18")
	estado.biscoitos = 18.0
	_esperar(estado.comprar("ponteiro"), "compra o segundo")
	_esperar(is_equal_approx(estado.poder_clique, 3.0), "dois ponteiros, clique 3")

	estado.biscoitos = 100.0
	_esperar(estado.comprar("vovo"), "compra a vovó")
	_esperar(is_equal_approx(estado.biscoitos_por_segundo, 1.0), "vovó dá 1/s")
	_esperar(is_equal_approx(estado.poder_clique, 3.0), "vovó não mexe no clique")
	estado.biscoitos = 0.0
	estado.avancar(0.5)
	_esperar(is_equal_approx(estado.biscoitos, 0.5), "meio segundo rende 0.5")
	estado.avancar(0.0)
	_esperar(is_equal_approx(estado.biscoitos, 0.5), "delta 0 não rende")

	estado.biscoitos = 5000.0
	_esperar(estado.comprar("fazenda"), "compra a fazenda")
	_esperar(is_equal_approx(estado.biscoitos_por_segundo, 9.0), "1 + 8 por segundo")
	_esperar(not estado.comprar("nao_existe"), "id inexistente")

	var ganho: float = estado.clicar()
	_esperar(is_equal_approx(ganho, estado.poder_clique), "clicar devolve o ganho")

	_esperar(estado.salvar(), "grava o save")
	var texto := FileAccess.get_file_as_string(_caminho)
	var dados = JSON.parse_string(texto)
	_esperar(typeof(dados) == TYPE_DICTIONARY, "save é um objeto")
	_esperar(not dados.has("poder_clique"), "save não congela o poder de clique")
	_esperar(int(dados["versao"]) == 1, "versão do save")

	var outro = _novo_estado()
	outro.carregar()
	_esperar(outro.quantidade("ponteiro") == 2, "load restaura ponteiros")
	_esperar(outro.quantidade("vovo") == 1, "load restaura vovó")
	_esperar(outro.quantidade("fazenda") == 1, "load restaura fazenda")
	_esperar(is_equal_approx(outro.poder_clique, 3.0), "load recalcula o clique")
	_esperar(is_equal_approx(outro.biscoitos_por_segundo, 9.0), "load recalcula o cps")
	_esperar(is_equal_approx(outro.biscoitos, estado.biscoitos), "load restaura o saldo")

	outro.zerar()
	_esperar(outro.quantidade("ponteiro") == 0, "zerar limpa compras")
	_esperar(is_equal_approx(outro.biscoitos, 0.0), "zerar limpa saldo")
	_esperar(is_equal_approx(outro.poder_clique, 1.0), "zerar volta o clique base")
	_esperar(is_equal_approx(outro.biscoitos_por_segundo, 0.0), "zerar zera o cps")
	var renascido = _novo_estado()
	renascido.carregar()
	_esperar(renascido.quantidade("fazenda") == 0, "o save zerado não traz a fazenda de volta")
	_esperar(is_equal_approx(renascido.biscoitos, 0.0), "o save zerado abre em 0")

	_gravar_bruto('{"versao":1,"biscoitos":-40,"tempo_jogado":-2,"comprados":{"ponteiro":2,"vovo":-5,"fantasma":9}}')
	var editado = _novo_estado()
	editado.carregar()
	_esperar(is_equal_approx(editado.biscoitos, 0.0), "saldo negativo vira 0")
	_esperar(editado.quantidade("ponteiro") == 2, "ponteiro editado carrega")
	_esperar(editado.quantidade("vovo") == 0, "quantidade negativa é ignorada")
	_esperar(not editado.comprados.has("fantasma"), "id desconhecido sai do save")
	_esperar(is_equal_approx(editado.poder_clique, 3.0), "bônus segue só o que é válido")

	# O motor imprime "Parse JSON failed" aqui. É o caso de save corrompido.
	_gravar_bruto("{isso nao e json")
	var corrompido = _novo_estado()
	corrompido.carregar()
	_esperar(is_equal_approx(corrompido.biscoitos, 0.0), "json ruim começa do zero")
	_esperar(corrompido.quantidade("ponteiro") == 0, "json ruim não compra nada")
	var backup := ProjectSettings.globalize_path(_caminho) + ".corrompido"
	_esperar(FileAccess.file_exists(backup), "save ruim foi arquivado")

	var mudo = _novo_estado()
	mudo.salvar_habilitado = false
	mudo.biscoitos = 80.0
	_esperar(not mudo.salvar(), "save desligado não grava")


func _novo_estado() -> Node:
	var estado = _Estado.new()
	_instancias.append(estado)
	estado.caminho_save = _caminho
	estado.recalcular()
	return estado


func _gravar_bruto(texto: String) -> void:
	var arquivo := FileAccess.open(_caminho, FileAccess.WRITE)
	arquivo.store_string(texto)
	arquivo.close()


func _limpar_arquivos() -> void:
	var absoluto := ProjectSettings.globalize_path(_caminho)
	if FileAccess.file_exists(absoluto):
		DirAccess.remove_absolute(absoluto)
	var backup := absoluto + ".corrompido"
	if FileAccess.file_exists(backup):
		DirAccess.remove_absolute(backup)
