# Biscoito Clicker

Protótipo jogável de um incremental no estilo Cookie Clicker, feito só com GDScript e nós nativos do Godot 4. Não usa plugins nem arquivos de imagem: o biscoito é desenhado em código quando o jogo abre.

A interface está em português (pt-BR).

![Tela em 1280×720, no meio de uma partida](capturas/tela.png)

A captura acima não é a tela inicial: a partida de exemplo já comprou ponteiros, vovós e uma fazenda. Ao abrir o jogo, o saldo começa em zero (ou no save anterior).

## Requisitos

- Godot **4.2** ou mais novo (testado no 4.7.2)
- Nada além disso: sem .NET, sem Asset Library

## Como abrir e rodar

1. Instale o Godot 4 em [godotengine.org/download](https://godotengine.org/download).
2. Na tela de projetos, escolha **Importar**.
3. Aponte para o `project.godot` desta pasta e confirme.
4. Aperte **F5** (Executar). A cena `scenes/principal.tscn` abre direto — ela está definida em `run/main_scene`.

Pelo terminal, na pasta do projeto:

```bash
godot --path .
```

Para só carregar o projeto e sair, sem janela:

```bash
godot --headless --path . --quit-after 60
```

### Testes da lógica

Preço, placar, compra, renda passiva e save (incluindo JSON inválido) estão em `tests/teste_logica.gd`:

```bash
godot --headless --path . --script res://tests/teste_logica.gd
```

A saída esperada é `OK` seguido do número de checagens, e o processo termina com código 0. O caso de save corrompido faz o motor imprimir `Parse JSON failed`; isso faz parte do teste.

## Controles

| Ação | Como |
| --- | --- |
| Ganhar biscoitos | Clique no biscoito, ou aperte **Espaço** / **Enter** (segurar repete) |
| Comprar melhoria | Botão **Comprar** na loja. Fica inativo quando o saldo não cobre o preço |
| Ver o saldo exato | Passe o mouse no número grande (o placar arredonda; a dica mostra o float) |
| Ver o sabor e a conta do preço | Passe o mouse em **Comprar** |
| Zerar a partida | Botão **Zerar**, e confirme. Não dá para desfazer |
| Salvar | Automático, a cada 5 segundos, ao zerar e ao fechar a janela |

A divisória entre o biscoito e a loja pode ser arrastada. A janela base é 1280×720 e acompanha o redimensionamento.

## Regras

- Cada clique rende `1 + soma dos bônus de clique`.
- Ponteiro aumenta o clique. Vovó, Fazenda, Mina e Fábrica somam biscoitos por segundo.
- A renda passiva entra aos poucos, usando o `delta` do quadro — não é um pulo de 1 em 1 segundo.
- Próximo preço de uma melhoria:

```text
teto(custo_base × 1,15 ^ quantidade_possuída)
```

No código o fator é `1.15` (ponto decimal). Exemplos do Ponteiro, que nasce em 15: 15, 18, 20, 23, 27, 31.

Números grandes no placar e nos preços usam sufixo: `1.2K`, `3.4M`, `1.5B`, e assim por diante.

O botão de compra olha o valor já arredondado do placar (uma casa abaixo de 1000). Se a tela mostra 18, dá para comprar um item de 18, mesmo que o float interno esteja em 17,96.

## Salvamento

Arquivo JSON em `user://save.json`. No Linux isso fica em:

```text
~/.local/share/godot/app_userdata/Biscoito Clicker/save.json
```

O save guarda a versão, o saldo, o tempo jogado e quantas unidades de cada melhoria existem. Poder de clique e biscoitos por segundo **não** são gravados: eles são recalculados pelo catálogo, para um JSON editado à mão não deixar o bônus mentindo para a loja.

Se o arquivo não for um JSON válido, ele é renomeado para `save.json.corrompido` e a partida recomeça. Saldo negativo ou id desconhecido é ignorado.

Exemplo:

```json
{
	"biscoitos": 42.5,
	"comprados": {
		"ponteiro": 2,
		"vovo": 1
	},
	"tempo_jogado": 80.0,
	"versao": 1
}
```

## Estrutura

```text
project.godot              nome, cena inicial, autoload, janela 1280×720
icon.svg                   ícone do projeto, desenhado em SVG
scenes/principal.tscn      cena raiz; a interface é montada pelo script
scripts/estado_do_jogo.gd  autoload: saldo, compras, tick, save
scripts/catalogo_melhorias.gd   dados das 5 melhorias e a fórmula de preço
scripts/formato_numero.gd  999, 1.2K, 3.4M
scripts/estilo.gd          cores, fonte do sistema e StyleBoxes
scripts/biscoito.gd        textura gerada, hit circular, animação de escala
scripts/linha_melhoria.gd  uma carta da loja, ligada nos sinais
scripts/principal.gd       layout, "+N" flutuante, atalhos, diálogo de zerar
tests/teste_logica.gd      checagens headless da regra e do save
```

A cena não instancia a loja no editor: `principal.gd` lê `CatalogoMelhorias.ITENS` e cria uma carta por item. Para entrar uma melhoria nova, basta acrescentar um dicionário nessa lista (id estável, nome, sabor, custo base, tipo `clique` ou `passivo`, valor e cor).

Sinais do autoload:

- `biscoitos_mudaram` — placar e botões (dá / não dá para pagar)
- `melhorias_mudaram` — quantidade e próximo preço
- `salvou` — o rodapé confirma ou avisa que não gravou

## Próximos passos

- **Prestígio.** Um reset voluntário que converte o saldo em um multiplicador permanente. O save já tem `versao`, então dá para acrescentar o campo sem quebrar partidas antigas.
- **Conquistas.** Uma lista pequena (primeiro clique, primeira vovó, 1 milhão) com data, disparada pelos sinais que já existem. Não precisa poll no `_process`.
- **Biscoito dourado.** Um segundo alvo que aparece por alguns segundos e dá um pico de renda ou um multiplicador curto. Encaixa como outro nó ao lado do biscoito, sem mexer na fórmula da loja.
- **Som.** Um clique gerado por `AudioStreamWAV` (sem arquivo externo) e um loop baixo de forno. O aperto do biscoito já é o gancho certo para disparar o som.
