# Requisitos

Fonte da verdade do escopo. Uma mudança de escopo é uma mudança neste arquivo.

O app tem duas áreas, cada uma com o próprio menu, e abre na última usada:

- **Investimentos**: carteira, notas, metas da carteira e aportes. É tudo o que vem abaixo, até [Dia a dia](#dia-a-dia).
- **Dia a dia**: o que entra e sai das contas e dos cartões, por categoria, e o orçamento do mês.

## O problema

Quem investe todo mês precisa decidir em quais ativos colocar a quantia. Pelo método do Diagrama do Cerrado, da AUVP, define quanto quer ter em cada classe, dá uma nota à qualidade de cada ativo, e o aporte vai para onde a carteira está mais longe da meta. O app tem um só usuário e roda na máquina dele, direto ou pelo Docker. Não tem login, então só responde nessa máquina, a não ser que o dono o abra para a rede dele.

## Etapas

1. **Carteira** — feita
2. **Preços automáticos** — feita
3. **Notas e metas** — feita
4. **Backup e restauração** — feita
5. **Onde aportar** — feita
6. **Registrar o aporte, histórico e desfazer** — feita

## Carteira

Sete classes: ações nacionais, ações internacionais, fundos imobiliários, REITs, criptomoedas, renda fixa e renda fixa internacional.

- Na renda variável, só ticker e quantidade: o app busca o preço. Na renda fixa, nome, instituição (opcional) e valor atual em reais.
- Quanto cada ativo e cada classe valem em reais e quanto representam da carteira. Ações internacionais e REITs têm preço em dólar.
- Corrigir quantidades e valores com rapidez, sem abrir ativo por ativo.
- Pausar os aportes em um ativo sem tirá-lo da carteira.
- Esconder os valores em todas as telas e deixar só as porcentagens, sem quantidades nem preços. A escolha vale por aparelho e continua ao voltar.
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

**Como divide:** na proporção do que falta. É o que mais se aproxima do resultado da ferramenta da AUVP, conferido com uma carteira real em 23/12/2026.

- Divide o aporte entre as classes abaixo da meta, na proporção do que falta em cada uma.
- Dentro de cada classe, divide entre os ativos abaixo do ideal, também na proporção do que falta. Aqui, só os ativos que podem receber aporte contam no ideal.
- Com o que sobrar do arredondamento, compra mais uma unidade de quem está mais longe do ideal, desde que o preço caiba na sobra e não passe do dobro do que falta para aquele ativo.

**Limites:**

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

| Compra | Valor |
|---|---|
| LOGI11 | 16 = R$ 2.400,00 |
| ACAO3 | 28 = R$ 1.120,00 |
| TECH | 0,6641 = R$ 717,23 |
| REIT | 0,8656 = R$ 257,09 |
| Tesouro | R$ 234,60 |
| SHOP11 | 2 = R$ 200,00 |
| BTC | 0,0000782 = R$ 39,10 |
| **Sobra** | **R$ 31,98** |

Se o resultado divergir, mostrar a conta em vez de mudar o esperado.

### O que o exemplo e o protótipo esclarecem

- A compra extra com a sobra vale só para o que se compra em unidades inteiras. Com frações, TECH receberia mais 0,0001 e a tabela não fecharia.
- A parte de uma classe em que ninguém pode receber vai para as outras, até a meta de cada uma. O protótipo passava da meta na compra da sobra; aqui, o que passa das metas fica como sobra.

## Registrar o aporte

- Aceitar a sugestão atualiza a carteira. O aporte entra no histórico, com data, compras e total.
- Nunca registrar uma sugestão diferente da que estava na tela, nem a mesma duas vezes.
- Desfazer o último aporte.

## Preços

- Ações, fundos, REITs, cripto e dólar se atualizam sozinhos enquanto o app está aberto e também a pedido, com fontes gratuitas. Renda fixa continua manual.
- O dólar é sempre o corrente, nunca digitado.
- A tela diz de quando são os preços. Se algum não atualizar, o app mantém o anterior e diz qual e por quê.
- O preço de um ativo pode ser informado à mão. Ele continua valendo, marcado como manual, até ser apagado.

## Backup

- Baixar, num arquivo só, tudo o que está no app: ativos, notas, metas, perguntas, respostas e histórico.
- Restaurar um desses arquivos substitui tudo, com confirmação. O que volta é exatamente o que foi salvo.
- Um arquivo inválido, danificado ou de uma versão mais nova do app não altera nada. Um de versão mais antiga continua servindo.
- O arquivo é um JSON, sem compactar, porque o Chrome se recusa a baixar um arquivo compactado de um endereço sem HTTPS, como o do Tailscale. Nele, `app` é sempre `groot`, `version` é a do banco de dados e `tables` tem as linhas de cada tabela.

## Instalar no celular

- No iPhone, o app pode ir para a Tela de Início, com ícone próprio, e abre em tela cheia, sem as barras do navegador, na última área usada.
- Não funciona sem conexão com a máquina em que roda, e nada fica guardado no celular além das preferências. Um service worker exigiria HTTPS, e o iPhone não precisa dele para instalar.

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

## Dia a dia

Conferido com dados reais do Santander, na conta e no cartão: chegam o final, as parcelas, a data da compra e as faturas. Do Nubank, só a conta foi conferida. Para ver as telas sem conectar um banco, `bin/rails sample:load` cria bancos de exemplo, e `script/pluggy_probe` mostra o que um banco manda.

1. **Revisar** — feita
2. **Orçamento** — feita
3. **Lançamentos e categorias** — feita
4. **Histórico do Organizze** — feita
5. **Bancos pelo Pluggy Passport** — feita, falta conferir um cartão do Nubank
6. **Palpites da IA** — feita, falta conferir com uma chave de verdade
7. **[Contas a pagar](#contas-a-pagar)** — feita, falta ver uma baixa com um pagamento de verdade

### O problema

O Organizze junta os lançamentos dos bancos, mas toda semana é preciso revisar dezenas deles à mão, inclusive de lugares já categorizados muitas vezes. Transferências entre contas da família entram como gasto e receita, e o orçamento do mês é calculado por fora. O app importa sozinho, aprende com as categorias do dono e deixa para revisar só o que precisa dele.

### Início

É onde o Dia a dia abre. Mostra só o que o app já sabe, nesta ordem: banco com problema, quantos lançamentos faltam revisar, o orçamento do mês e as categorias que passaram, as contas a pagar, o saldo das contas e a fatura atual de cada cartão. Contas e cartões sem conexão não aparecem, porque o saldo deles não é atualizado.

No celular, o menu fica embaixo: Início, Lançamentos, Revisar, Orçamento e Mais, que leva a Contas a pagar, Categorias, Conexões e Acertos.

### Conexões

- Contas e cartões por Open Finance, com o Pluggy Passport (antigo Meu Pluggy), de qualquer banco que ele conecte.
- As contas podem ser de mais de uma pessoa da família, e cada uma autoriza com o próprio acesso.
- Os lançamentos novos chegam sozinhos, uma vez por dia. A tela diz quando cada banco atualizou pela última vez.
- Um cartão que nunca foi usado não aparece. Ele entra sozinho quando tiver a primeira compra ou fatura.
- Se uma conexão cair, o app avisa e diz o que fazer. O que já foi importado continua lá.
- O mesmo lançamento nunca entra duas vezes. Se o banco mudar um lançamento, ele é atualizado e mantém a categoria escolhida.

### Histórico do Organizze

Vêm as categorias e os lançamentos já categorizados, para o app começar sabendo. Um lançamento que vier do Organizze e também do banco aparece uma vez só.

### Categorias

Criar, renomear e arquivar categorias e subcategorias, de despesa e de receita. O gasto de uma subcategoria conta na principal. Renomear não faz o app esquecer o que aprendeu.

### Revisar

É a tela mais importante: abrir, resolver e fechar em poucos minutos, inclusive no celular.

- Cada lançamento novo mostra data, descrição, valor, conta ou cartão com o final, parcela (se houver), a categoria proposta e por que ela foi proposta. Por exemplo: "igual às 3 últimas vezes".
- Três grupos: **Certeza**, já marcados para confirmar todos de uma vez; **Sugestão**, com uma proposta para aceitar ou trocar; e **Novo**, que o app nunca viu.
- Trocar a categoria com o mínimo de toques. Selecionar vários e aplicar a mesma.
- Nada é confirmado sem o dono, nem os que têm certeza.
- Um lançamento confirmado pode ser corrigido depois, e o app aprende com isso também.

### Aprendizado

O app aprende só com o que foi confirmado. Compara lançamentos do mesmo tipo (entrada com entrada, saída com saída) e trata como **mesmo nome** as descrições que só mudam em números, pontuação, acentos ou maiúsculas.

Para propor a categoria, segue esta ordem:

1. **Mesmo nome no mesmo cartão**, se já apareceu ali 2 vezes ou mais.
2. Se não, **mesmo nome em qualquer conta ou cartão**.
3. Se o nome é inédito, **o cartão**: se ele já tem 5 compras ou mais e pelo menos 70% delas são da mesma categoria, propõe essa categoria. Alguns finais são de cartões adicionais, que quase sempre vão para "Cartões adicionais".
4. Se nada disso resolver, o lançamento é **Novo**. Uma IA pode dar um palpite usando as categorias e exemplos do dono.

Nos casos 1 e 2, a proposta é a categoria mais usada; em empate, a mais recente. É **Certeza** se há 2 exemplos ou mais e pelo menos 90% são da mesma categoria. Se não, é **Sugestão**. O cartão sozinho só gera Sugestão. O palpite da IA vem identificado como tal e nunca vira Certeza por conta própria.

**Quando uma Certeza é corrigida**, o app esquece o que valia antes para aquele nome, em todos os cartões. Passa a contar só a partir da correção, que já é o primeiro exemplo. A Certeza volta quando houver 2 exemplos ou mais desde então, todos na mesma categoria.

Para a IA vão só a descrição, o valor, as categorias e os exemplos. Nunca saldos, números de conta ou de cartão. Sem IA, o app funciona normalmente e o lançamento só fica sem palpite.

A cada mês, o app mostra quantas propostas foram aceitas sem trocar, em cada grupo.

#### Exemplo de conferência

Já confirmado, tudo despesa:

| Descrição | Final do cartão | Categoria |
|---|---|---|
| MERCADO BOM | 1111 | Mercado, 3 vezes |
| POSTO SOL | 1111 | Carros, 1 vez |
| UBER TRIP | 1111 | Carros, depois Viagens, depois Carros |
| FARMACIA VIDA | 1111 | Saúde, 2 vezes |
| FARMACIA VIDA | 2222 | Cartões adicionais, 2 vezes |
| LOJA AZUL | 2222 | Cartões adicionais, 1 vez |
| PADARIA REAL | 2222 | Cartões adicionais, 1 vez |
| RESTAURANTE LUA | 2222 | Comida fora, 1 vez |

O que chega e o que o app deve propor:

| Descrição | Final | Proposta | Grupo |
|---|---|---|---|
| Mercado Bom #0042 | 1111 | Mercado | Certeza |
| POSTO SOL | 1111 | Carros | Sugestão |
| UBER TRIP | 1111 | Carros | Sugestão |
| FARMACIA VIDA | 1111 | Saúde | Certeza |
| FARMACIA VIDA | 2222 | Cartões adicionais | Certeza |
| LIVRARIA NOVA | 2222 | Cartões adicionais, por causa do cartão | Sugestão |
| LIVRARIA NOVA | 1111 | nenhuma, ou palpite da IA | Novo |

Se "Mercado Bom #0042" for trocado para Casa, o próximo MERCADO BOM vem como **Casa, Sugestão**. Aceito esse, o seguinte vem como **Casa, Certeza**.

### Não contar dinheiro duas vezes

- **Transferência interna**, entre contas do dono ou da família, não é gasto nem receita. O app reconhece as duas pontas, propõe o par e o dono confirma.
- **Pagamento de fatura** também não é gasto. O que conta são as compras do cartão.
- **Estorno** diminui o gasto da categoria.
- **Compra parcelada:** cada parcela conta no mês dela.

### Orçamento

Chama-se Orçamento, e não Metas, porque Metas já é a tela das classes da carteira.

- O dono define que percentual do salário vai para cada categoria. A soma precisa ser 100%. Começa com:

| Categoria | % do salário |
|---|---|
| Liberdade Financeira | 30 |
| Metas | 24 |
| Custos Fixos | 20 |
| Conforto | 20 |
| Prazeres | 5 |
| Conhecimento | 1 |

- Todo mês, o app soma o que entrou na categoria **Salário** e calcula o valor de cada categoria em reais. Outras receitas não contam. Se entrar mais salário, os valores acompanham.
- Enquanto o salário do mês não entrar, valem os valores do mês anterior, identificados como provisórios.
- O valor de um mês pode ser ajustado sem mudar os percentuais. Meses passados não mudam quando os percentuais mudam.
- Cada categoria mostra o valor previsto, o gasto, quanto ainda dá para gastar e se passou. Tocar nela mostra os lançamentos.
- Só o que foi confirmado entra no gasto. O que falta revisar aparece à parte, com o total, para deixar claro que o número está incompleto.

#### Exemplo de conferência

Salário do mês: R$ 12.345,67. Os centavos são arredondados para baixo e a diferença vai para a categoria de maior percentual:

| Categoria | Valor |
|---|---|
| Liberdade Financeira | R$ 3.703,72 |
| Metas | R$ 2.962,96 |
| Custos Fixos | R$ 2.469,13 |
| Conforto | R$ 2.469,13 |
| Prazeres | R$ 617,28 |
| Conhecimento | R$ 123,45 |
| **Total** | **R$ 12.345,67** |

No mesmo mês foram confirmados: uma compra de R$ 500,00 no cartão em Mercado, que fica dentro de Custos Fixos; um estorno de R$ 80,00 em Mercado; o pagamento da fatura, de R$ 500,00; e uma transferência de R$ 1.000,00 entre contas da família. Custos Fixos deve mostrar **R$ 420,00 gastos e R$ 2.049,13 disponíveis**. A receita do mês continua R$ 12.345,67.

Se o resultado divergir, mostrar a conta em vez de mudar o esperado.

### Lançamentos

Buscar por descrição e filtrar por mês, conta ou cartão e categoria. Os lançamentos ficam agrupados pelo dia em que contam. O saldo de cada conta e a fatura atual de cada cartão, com o vencimento, ficam no Início.

### Contas a pagar

Sem isso, é preciso lembrar das contas por fora, ou lançá-las à mão e apagar cada uma quando o banco traz o pagamento.

- Uma conta tem descrição, valor aproximado e o dia do mês em que vence.
- O **Início** mostra o que vence nos próximos 10 dias e o que passou do dia. **Revisar** diz no topo quantas são.
- Quando o pagamento chega pelo banco, a conta do mês recebe baixa sozinha. Nada precisa ser apagado.
- O pagamento é reconhecido pelo valor exato ou, se o dono disser como ele aparece no banco, por esse nome, com até 50% de diferença no valor. Vale de 10 dias antes a 17 dias depois do vencimento.
- O que é pago por uma conta que o app não vê recebe baixa em **Já paguei**, que pode ser desfeito.
- É só um aviso: não entra no gasto nem no orçamento. O que conta é o pagamento que veio do banco.
- O app não manda notificações.

### Dados

- O backup do app inclui o Dia a dia. As credenciais do Pluggy ficam fora dele.
- O Dia a dia é opcional: sem banco conectado, Investimentos funciona como sempre.

## Fora do escopo

- **Investimentos:** comprar ou vender de verdade, sugerir vendas, recomendar ativos, conectar com corretora, calcular rentabilidade, proventos ou imposto.
- **Dia a dia:** agenda, além das contas a pagar, relatórios e gráficos de análise, fazer pagamentos ou transferências, e lançar gastos à mão.
- **Nos dois:** ter outros usuários.
