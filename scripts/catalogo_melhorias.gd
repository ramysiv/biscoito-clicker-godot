class_name CatalogoMelhorias
extends RefCounted
## Catálogo das melhorias. É a única lista de nomes, custos e efeitos.
## O estado do jogo e a loja só leem daqui.
##
## Os ids são estáveis: entram no JSON do save. Renomear um id zera
## aquela contagem em partidas antigas.
##
## Próximo preço = teto(custo_base × FATOR_CUSTO ^ quantidade_possuída).


const FATOR_CUSTO := 1.15
const TIPO_CLIQUE := "clique"
const TIPO_PASSIVO := "passivo"
const LIMITE_COMPRAS := 2000

const ITENS: Array[Dictionary] = [
	{
		"id": "ponteiro",
		"nome": "Ponteiro",
		"sabor": "Um dedo extra no clique.",
		"custo_base": 15.0,
		"tipo": TIPO_CLIQUE,
		"valor": 1.0,
		"cor": "e07a3d",
		"sigla": "Pt",
	},
	{
		"id": "vovo",
		"nome": "Vovó",
		"sabor": "Assa sem parar.",
		"custo_base": 100.0,
		"tipo": TIPO_PASSIVO,
		"valor": 1.0,
		"cor": "c46b8a",
		"sigla": "Vó",
	},
	{
		"id": "fazenda",
		"nome": "Fazenda",
		"sabor": "Trigo que vira massa.",
		"custo_base": 1100.0,
		"tipo": TIPO_PASSIVO,
		"valor": 8.0,
		"cor": "7d9a4e",
		"sigla": "Fz",
	},
	{
		"id": "mina",
		"nome": "Mina",
		"sabor": "Chocolate lá do fundo.",
		"custo_base": 12000.0,
		"tipo": TIPO_PASSIVO,
		"valor": 47.0,
		"cor": "c4a574",
		"sigla": "Mi",
	},
	{
		"id": "fabrica",
		"nome": "Fábrica",
		"sabor": "Fornos em esteira.",
		"custo_base": 130000.0,
		"tipo": TIPO_PASSIVO,
		"valor": 260.0,
		"cor": "7f93ad",
		"sigla": "Fb",
	},
]


static func obter(id: String) -> Dictionary:
	for item in ITENS:
		if str(item.get("id", "")) == id:
			return item
	return {}


static func existe(id: String) -> bool:
	return not obter(id).is_empty()


static func descrever_efeito(item: Dictionary) -> String:
	var quantidade := FormatoNumero.formatar(float(item.get("valor", 0.0)))
	if str(item.get("tipo", "")) == TIPO_CLIQUE:
		return "+%s por clique" % quantidade
	return "+%s por segundo" % quantidade


## teto(custo_base × 1.15 ^ quantidade), com uma folga para o erro binário
## do float não empurrar um inteiro exato para o próximo preço.
static func calcular_custo(custo_base: float, quantidade: int) -> int:
	var qtd := clampi(quantidade, 0, LIMITE_COMPRAS)
	var bruto := custo_base * pow(FATOR_CUSTO, qtd)
	if not is_finite(bruto) or bruto >= 1e15:
		return 1000000000000000
	# round() no Godot 4.7 devolve Variant; o tipo explícito evita o aviso-erro.
	var inteiro: float = float(round(bruto))
	if absf(bruto - inteiro) < 0.0001:
		bruto = inteiro
	return ceili(bruto)
