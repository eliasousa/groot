# Requisitos

Fonte da verdade do escopo. Uma mudança de escopo é uma mudança neste arquivo.

## O problema

Quem investe todo mês precisa decidir em quais ativos colocar a quantia. Pelo método do Diagrama do Cerrado, da AUVP, define quanto quer ter em cada classe, dá uma nota à qualidade de cada ativo, e o aporte vai para onde a carteira está mais longe da meta. O app tem um só usuário e roda na máquina dele, direto ou pelo Docker. Não tem login, então só responde nessa máquina, a não ser que o dono o abra para a rede dele.

## Etapas

1. **Carteira** — feita
2. **Preços automáticos** — feita
3. **Notas e metas** — feita
4. **Importar o backup do protótipo** — feita
5. **Onde aportar** — feita
6. **Registrar o aporte, histórico e desfazer** — feita

## Carteira

Sete classes: ações nacionais, ações internacionais, fundos imobiliários, REITs, criptomoedas, renda fixa e renda fixa internacional.

- Na renda variável, só ticker e quantidade: o app busca o preço. Na renda fixa, nome, instituição (opcional) e valor atual em reais.
- Quanto cada ativo e cada classe valem em reais e quanto representam da carteira. Ações internacionais e REITs têm preço em dólar.
- Corrigir quantidades e valores com rapidez, sem abrir ativo por ativo.
- Pausar os aportes em um ativo sem tirá-lo da carteira.
- Preencher ou atualizar a carteira pelo terminal, com um agente, a partir do que houver: um print, uma planilha, um extrato. Antes de gravar, ver o que muda. O que não foi citado fica como está, e um dado inválido não altera nada.

## Notas

- Ações nacionais e internacionais respondem a 11 perguntas de sim ou não. Fundos imobiliários e REITs, a 6.
- Cada SIM soma 1 ponto e cada NÃO tira 1. Pergunta sem resposta não conta, e a tela mostra quantas faltam.
- Em cripto e renda fixa, a nota é digitada.
- As perguntas são sobre empresas e fundos de imóveis, e não servem para um ETF. Nele, a nota também é digitada. Em qualquer ativo com perguntas, a nota digitada vale no lugar das respostas até ser apagada.
- Criar, editar e excluir perguntas, ou voltar às padrão. As notas acompanham a mudança.

## Metas e situação

- Percentual da carteira em cada classe. A soma precisa ser 100%.
- Comparar o percentual atual de cada classe com a meta.
- Percentual ideal de cada ativo: a meta da classe dividida entre os ativos dela na proporção das notas positivas. Um ativo pausado não entra na divisão.
- Cada ativo mostra "Comprar" se está abaixo do ideal, "Aguardar" se não está, ou "Fora", com o motivo, se não pode receber aporte.

## Onde aportar

Informado o valor, o app diz o que comprar, quanto de cada, quanto sobra e como a carteira fica depois. Calcular não muda nada na carteira.

**Quem pode receber:** ativos com nota maior que zero, com preço conhecido, que já estão na carteira e não estão pausados. Uma opção inclui também os de quantidade zero.

**Quanto falta em cada classe:** a meta aplicada à carteira já somada ao aporte, menos o que a classe vale hoje.

**Modo AUVP, o padrão:** começa pela classe em que falta mais dinheiro e compra só o ativo de maior nota dela. Em empate, o mais distante do ideal. Quando a classe chega à meta, passa para a próxima, até o dinheiro acabar.

**Modo proporcional:**

- Divide o aporte entre as classes abaixo da meta, na proporção do que falta em cada uma.
- Dentro de cada classe, divide entre os ativos abaixo do ideal, também na proporção do que falta. Aqui, só os ativos que podem receber aporte contam no ideal.
- Com o que sobrar do arredondamento, compra mais uma unidade de quem está mais longe do ideal, desde que o preço caiba na sobra e não passe do dobro do que falta para aquele ativo.

**Nos dois modos:**

- Ações nacionais e fundos imobiliários são comprados em unidades inteiras. Ações internacionais e REITs aceitam até 4 casas decimais; cripto, até 8.
- O total nunca passa do aporte. O que não couber aparece como sobra.
- Se uma classe está abaixo da meta mas nenhum ativo dela pode receber, o app explica por quê e segue com as outras.
- Se uma unidade custa mais do que a parte daquela classe, ele avisa e segue.
- As quantidades são arredondadas para baixo e o custo de cada compra, para cima, ao centavo.

### Exemplo de conferência

Dólar a R$ 5,40. Metas: ações nacionais 25%, ações internacionais 15%, fundos imobiliários 20%, REITs 5%, cripto 5%, renda fixa 30%. A carteira vale R$ 35.782,00.

| Ativo | Classe | Quantidade | Preço | Nota |
|---|---|---|---|---|
| ACAO3 | Ações nacionais | 100 | R$ 40 | 9 |
| BANCO4 | Ações nacionais | 150 | R$ 30 | 5 |
| RISCO3 | Ações nacionais | 50 | R$ 12 | −3 |
| TECH | Ações internacionais | 5 | US$ 200 | 7 |
| LOGI11 | Fundos imobiliários | 20 | R$ 150 | 4 |
| SHOP11 | Fundos imobiliários | 25 | R$ 100 | 2 |
| REIT | REITs | 6 | US$ 55 | 4 |
| BTC | Cripto | 0,004 | R$ 500.000 | 5 |
| Tesouro | Renda fixa | – | R$ 12.000 no total | 10 |

Um aporte de R$ 5.000,00 deve dar:

| Compra | Modo AUVP | Modo proporcional |
|---|---|---|
| LOGI11 | 17 = R$ 2.550,00 | 16 = R$ 2.400,00 |
| ACAO3 | 27 = R$ 1.080,00 | 28 = R$ 1.120,00 |
| TECH | 0,6641 = R$ 717,23 | 0,6641 = R$ 717,23 |
| REIT | 0,8656 = R$ 257,09 | 0,8656 = R$ 257,09 |
| Tesouro | R$ 234,60 | R$ 234,60 |
| SHOP11 | – | 2 = R$ 200,00 |
| BTC | 0,0000782 = R$ 39,10 | 0,0000782 = R$ 39,10 |
| **Sobra** | **R$ 121,98** | **R$ 31,98** |

Se o resultado divergir, mostrar a conta em vez de mudar o esperado.

### O que o exemplo e o protótipo esclarecem

- A compra extra com a sobra vale só para o que se compra em unidades inteiras. Com frações, TECH receberia mais 0,0001 e a tabela não fecharia.
- No modo proporcional, a parte de uma classe em que ninguém pode receber vai para as outras, até a meta de cada uma. O protótipo passava da meta na compra da sobra; aqui, o que passa das metas fica como sobra.

## Registrar o aporte

- Aceitar a sugestão atualiza a carteira. O aporte entra no histórico, com data, compras e total.
- Nunca registrar uma sugestão diferente da que estava na tela, nem a mesma duas vezes.
- Desfazer o último aporte.

## Preços

- Ações, fundos, REITs, cripto e dólar se atualizam sozinhos enquanto o app está aberto e também a pedido, com fontes gratuitas. Renda fixa continua manual.
- O dólar é sempre o corrente, nunca digitado.
- A tela diz de quando são os preços. Se algum não atualizar, o app mantém o anterior e diz qual e por quê.
- O preço de um ativo pode ser informado à mão. Ele continua valendo, marcado como manual, até ser apagado.

## Importar do protótipo

O backup exportado pelo protótipo substitui a carteira, com confirmação. Um arquivo inválido não altera nada.

O arquivo é um JSON:

- `v`: sempre `1`. `dolar`: número. `modo`: `auvp` ou `prop`. `zerados`: inclui ativos de quantidade zero.
- `metas`: percentual por classe. As chaves são `acoes_br`, `acoes_int`, `fiis`, `reits`, `cripto`, `rf` e `rf_int`.
- `perguntas`: lista de `{id, diag, criterio, texto}`, com `diag` igual a `acoes` ou `fiis`. As padrão têm os ids `p0` a `p16`, na ordem abaixo.
- `ativos`: lista de `{id, classe, nome, local, qtd, preco, valor, forca, pausado, resp}`. `preco` está na moeda da classe, `valor` é o da renda fixa, `forca` é a nota digitada e `resp` liga o id da pergunta a `s` ou `n`. Campos vazios podem faltar.
- `historico`: lista de `{data, total, itens: [{nome, valor, qtd}]}`, da mais antiga para a mais nova.
- `ex`, `cotadoEm` e `falhas` podem vir junto. `ex` marca a carteira de exemplo.

## Perguntas padrão

SIM é sempre a resposta boa.

**Ações**

1. ROE — O retorno sobre o patrimônio fica consistentemente acima de 5%?
2. Crescimento — Receita ou lucro cresceram mais de 5% ao ano nos últimos 5 anos?
3. Dividendos — Paga dividendos com regularidade?
4. Tecnologia — Investe em pesquisa e inovação, sem depender de um modelo obsoleto?
5. Tempo de mercado — Tem mais de 30 anos de existência?
6. Vantagem competitiva — É líder ou tem uma vantagem difícil de copiar?
7. Perenidade — O setor deve continuar relevante daqui a 100 anos?
8. Tamanho — É uma empresa grande e consolidada (blue chip)?
9. Governança — Tem boa gestão e histórico limpo de governança?
10. Independência — É livre de controle estatal e de cliente único?
11. Endividamento — A dívida líquida é baixa em relação ao EBITDA?

**Fundos imobiliários e REITs**

1. Localização — Os imóveis ficam em regiões nobres?
2. Propriedades — Os imóveis são novos e exigem pouca manutenção?
3. P/VP — É negociado abaixo do valor patrimonial (P/VP menor que 1)?
4. Dividendos — Distribui rendimentos de forma consistente há mais de 4 anos?
5. Dependência — Tem vários inquilinos e vários imóveis?
6. Yield — O yield está na média do segmento ou acima dela?

## Fora do escopo

Comprar ou vender de verdade, sugerir vendas, recomendar ativos, conectar com corretora ou banco, calcular rentabilidade, proventos ou imposto, e ter outros usuários.
