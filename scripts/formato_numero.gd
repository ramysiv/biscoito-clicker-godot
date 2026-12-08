class_name FormatoNumero
extends RefCounted
## Formata quantidades no estilo dos jogos incrementais.
##
## Abaixo de 1000 o placar usa uma casa decimal e esconde o ".0"
## (12, 12.5, 0.5). A partir de 1000 usa sufixo: 1.2K, 3.4M, 1.5B.
## O ponto decimal é de propósito — os exemplos do protótipo são 1.2K e 3.4M.


const _SUFIXOS: PackedStringArray = [
	"K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc",
]


static func formatar(valor: float) -> String:
	if is_nan(valor) or is_inf(valor):
		return "0"
	var sinal := "-" if valor < 0.0 else ""
	var n := absf(valor)
	if n < 10.0:
		return sinal + _duas_casas(n)
	if n < 1000.0:
		var decimos := int(round(n * 10.0))
		# 999.96 vira 1000 e precisa do sufixo, senão o placar mostra "1000".
		if decimos < 10000:
			return sinal + _juntar(decimos, -1)
		n = float(decimos) / 10.0
	return sinal + _formatar_grande(n)


## Mesma precisão do placar quando o valor ainda cabe em uma casa.
## A loja usa isto para não deixar o botão desligado quando o número
## na tela já mostra o preço.
static func arredondar_visivel(valor: float) -> float:
	if absf(valor) >= 1000.0:
		return valor
	return round(valor * 10.0) / 10.0


static func _duas_casas(n: float) -> String:
	var centesimos := int(round(n * 100.0))
	if centesimos >= 1000:
		return _juntar(int(round(float(centesimos) / 10.0)), -1)
	var parte := int(centesimos / 100.0)
	var frac := centesimos % 100
	if frac == 0:
		return str(parte)
	if frac % 10 == 0:
		return "%d.%d" % [parte, int(frac / 10.0)]
	# Duas casas sem depender de largura no formatador (%02d não é portátil).
	if frac < 10:
		return "%d.0%d" % [parte, frac]
	return "%d.%d" % [parte, frac]


static func _formatar_grande(n: float) -> String:
	var indice := -1
	var ultimo := _SUFIXOS.size() - 1
	while n >= 1000.0 and indice < ultimo:
		n /= 1000.0
		indice += 1
	var decimos := int(round(n * 10.0))
	# 999.95K arredonda para 1000.0K e sobe para 1M.
	if decimos >= 10000 and indice < ultimo:
		indice += 1
		decimos = int(round(float(decimos) / 1000.0))
	return _juntar(decimos, indice)


static func _juntar(decimos: int, indice: int) -> String:
	var parte := int(decimos / 10.0)
	var fracao := decimos % 10
	var sufixo := "" if indice < 0 else _SUFIXOS[indice]
	if fracao == 0:
		return "%d%s" % [parte, sufixo]
	return "%d.%d%s" % [parte, fracao, sufixo]
