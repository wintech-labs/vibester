# Vibester — Design System

> Referência do sistema visual do app mobile. O código em `lib/theme/` e
> `lib/widgets/` é a fonte de verdade; este documento explica **por que** cada
> peça existe e **quando** usá-la.

---

## 1. A ideia

O Vibester é uma **plataforma urbana de descoberta**, não um catálogo de
eventos. A linguagem visual segue disso: a interface se comporta como um muro
de cartazes da cidade — foto grande, tipografia que grita, etiqueta impressa
por cima, textura de papel e concreto — mas com o rigor de um produto digital
premium: hierarquia clara, espaço negativo, movimento com propósito.

```text
STREET ART  +  PREMIUM DIGITAL PRODUCT
```

A regra que separa uma coisa da outra: **arte urbana é linguagem de marca, não
decoração**. Todo elemento gráfico tem função (ver §5). Se um sticker não está
destacando nada, ele sai.

---

## 2. Cor — `lib/theme/app_colors.dart`

A paleta é patrimônio da marca e **não muda**. Os seis tokens originais
seguem intactos:

| Token      | Escuro     | Papel                                        |
|------------|------------|----------------------------------------------|
| `noturno`  | `#0C0910`  | Fundo de tela                                 |
| `navy`     | `#17112A`  | Base das superfícies                          |
| `ambar`    | `#F88806`  | Marca, ação principal, estado ativo           |
| `brasa`    | `#FF4D1C`  | Urgência: agora, ao vivo, cheio, erro social  |
| `grey`     | `#94A3B8`  | Neutro de traço                               |
| `darkGrey` | `#0E0E0E`  | Legado (superfícies antigas)                  |

Mais os tokens de texto (`textPrimary`…`textDisabled`), `border` e `error`.

### Superfícies derivadas (novas, sem cor nova)

Profundidade se resolve por **camada**, não por matiz. Tudo abaixo é
`navy`/`grey`/preto em opacidade — o app continua cromaticamente idêntico:

- `background` — alias de `noturno`.
- `surface` — primeira camada (bloco, campo, célula).
- `surfaceRaised` — segunda camada (sheet, painel).
- `hairline` — fio estrutural de 1px.
- `outline` — contorno visível (chip, moldura).
- `scrim` / `photoScrim` — véu de leitura sobre foto (preto real: escurecer com
  `noturno` tingiria a foto de roxo).
- `live` — alias semântico de `brasa`, para "acontecendo agora".
- `ink` / `onFill(cor)` / `onAmbar` / `onBrasa` — **cor de texto sobre
  preenchimento sólido**. Nunca escreva `Colors.white` em cima de `ambar` ou
  `brasa`: branco sobre `ambar` dá **2,47:1**, abaixo do piso de 3:1 da WCAG
  (era o rótulo de todo botão principal, chip selecionado e tag de marca).
  `onFill` escolhe entre a tinta escura e o branco pela razão de contraste
  real — sobre `ambar` a tinta dá 8:1, e de quebra fica com cara de tinta
  preta sobre papel laranja, que é a direção de cartaz do produto.

**Nunca** hardcode um hex novo. Se falta uma cor, ela é derivada de um token.

---

## 3. Tipografia — `lib/theme/app_typography.dart`

Duas vozes. A primeira faz reconhecer uma tela do Vibester com o logotipo
coberto; a segunda é para ler, na rua, andando.

```text
ANYBODY → título, nome de rolê e de lugar, botão, aba, filtro, adesivo, número
INTER   → todo o resto: detalhe, corpo, campo, hora, distância
```

**Anybody** é uma fonte variável com eixo de **largura** (`wdth` 50–150). Larga,
pesada e **sempre em maiúscula**. Quem escreve na tela é o `FitText`
(`widgets/common/fit_text.dart`): o nome estreita ou alarga a própria letra até
caber, em vez de quebrar no meio ou virar reticências.

| Token | Corpo | Uso |
|---|---|---|
| `displayHuge` | 56 | manchete de tela cheia; uma por tela. No topo do evento, 84 |
| `displayLarge` | 54 | título de tela (`ScreenHeader`) e nome no topo do detalhe |
| `poster` | 32 | nome escrito sobre foto grande |
| `displayMedium` | 28 | título de seção (`SectionHeader`) e de diálogo |
| `headlineLarge` | 24 | título de folha |
| `headlineMedium` | 21 | título de bloco dentro da tela (`BlockTitle`) |
| `headlineSmall` | 20 | nome de lugar ou rolê em lista |
| `button` · `tab` · `sticker` | 18 · 16 · 14 | rótulo de botão, de aba e de adesivo; o 14 também é o do filtro (`VibesterChip`) |
| `number` | 28 | número que é informação: contador, nota, dia do mês, código |

**Inter** (400/500/600/700) é a fonte do tema, então todo `Text` já nasce nela:
`titleLarge` 18 · `titleMedium` 17 · `titleSmall` 16 · `bodyLarge` 17 ·
`bodyMedium` 16 · `bodySmall` 14 · `labelLarge` 15 · `labelMedium` 14 ·
`labelSmall` 13 · `meta` 14.

### Regras

1. **Token em Anybody só dentro de `FitText`.** `Text` com `headlineSmall` sai
   em minúscula, e a fonte do app foi ajustada para maiúscula.
2. **Texto em caixa normal no código.** Escreva `'Seus rolês'`, nunca
   `'SEUS ROLÊS'` nem `.toUpperCase()`: a maiúscula é da tipografia, e o leitor
   de tela não soletra a palavra.
3. **Nada abaixo de 13.** Rótulo miúdo, espaçado e em maiúscula não existe
   mais. A informação vira frase: `21h30 · Filin`, `há 6 min`, `850 m`.
4. **Sem linha miúda em cima do título.** Ou ela repetia o título, ou era
   informação de verdade; nesse caso é o `subtitle`, em frase, embaixo.
5. **`fill: true` só em título de tela e nome em destaque.** Em lista, não. O
   título enche a margem: a letra alarga até o fim do eixo e, se ainda faltar
   pouco, o corpo cresce. Para nome próprio, `maxWidth` segura a largura (108
   no perfil, 122 no lugar) e ele ocupa só o que a letra pede.
6. **Texto que informa não usa `textDisabled`.** Detalhe é `textSecondary`;
   apoio é `textMuted`.
7. **Texto colorido usa `accentText`/`liveText`**, não `ambar`/`brasa`: no tema
   claro o laranja não tem contraste para letra, e os dois viram tinta.

---

## 4. Espaço, raio e traço — `lib/theme/app_spacing.dart`

`AppSpacing`: `xxs 2 · xs 4 · sm 8 · md 12 · lg 16 · xl 24 · xxl 32 · huge 48`,
mais `screen 20` (margem lateral de toda tela) e `dockGap 108` (respiro no fim
de lista rolável, pra navbar não cobrir o último item).

`AppRadius` — o raio comunica a natureza do elemento, então **não é tudo
arredondado igual**:

- `none` — cartaz, quina viva
- `sticker 4` — etiqueta, recorte de papel
- `sm 8` — miniatura, chip retangular
- `md 14` — superfície padrão
- `lg 24` — hero, bottom sheet
- `pill` — ação, filtro

**Canto rasgado**: cards de conteúdo (evento, lugar, post, foto de perfil) usam
`BorderRadius.only(topLeft, topRight, bottomRight)` — a quina inferior esquerda
fica reta. É a assinatura de forma do produto.

`AppStroke`: `hairline 1 · regular 1.5 · marker 2.5`.

---

## 5. Grafite — `lib/widgets/graffiti/`

Cada peça tem **uma** função. Sem função, não entra.

| Peça | Função | Regra |
|---|---|---|
| `Grain` | atmosfera | opacidade ≤ 0.08; um `drawPoints` por pintura, `shouldRepaint` falso |
| `SprayGlow` | profundidade | `RadialGradient`, nunca `BackdropFilter` (blur custa uma passada de GPU por frame) |
| `BrushRule` | separação | só entre **seções**, nunca entre itens de lista |
| `StickerTag` | destaque ("Hoje", "Rolando agora", categoria no topo do evento) | **no máximo um por composição** |
| `TornEdge` | a foto como papel arrancado do muro | **só** no topo do detalhe do evento |
| `HalftonePhoto` | a foto impressa em retícula de duas tintas | **só** no Explorar (categorias e resultados de rolê) e no muro do onboarding |
| `TornPaper` | um pedaço de cartaz, rasgado nos lados pedidos | **só** no onboarding |
| `PasteIn` · `TearReveal` · `PosterRip` | colar, rasgar para revelar e rasgar a tela | **só** no onboarding e na saída dele |
| `ScribbleMark` | personalidade | **no máximo um por tela**, sempre apontando pra algo real |

Todos são determinísticos (mesma semente → mesmo desenho), então nada "pisca"
ao rolar a tela.

### Onde o papel rasga

`TornEdge` rasga a base da foto, com uma transição macia entre a imagem e a
fibra do papel. Vale no **topo do detalhe do evento**, e em mais nenhum lugar:
foto postada por gente (feed, perfil, grade) e foto de estabelecimento ficam
inteiras, com o canto de sempre.

### Onde a foto vira retícula

`HalftonePhoto` imprime a foto uma vez, no aparelho, em preto da noite e uma
tinta. No Explorar ela é `soft` (ponto miúdo, contraste baixo) e cada categoria
tem a sua cor de `PrintInks`. Vale nas **categorias e resultados de rolê do Explorar**, com os
quatro cantos arredondados. Em `EventPosterCard` é opt-in (`halftone: true`), e
a tinta segue a moldura: brasa no que está rolando, âmbar no resto.

O onboarding é a exceção inteira: ali tudo é cartaz.

A **tela de entrada** (`InitialScreen`) também é impressa: a pista em retícula
fina, tinta brasa e âmbar, sumindo em degradê no noturno, onde ficam a frase e
os botões. A imagem sai pronta de `tool/entrance_print.py`. Como no onboarding,
o tema é o do papel: ela é escura também no tema claro.

### Onboarding — cartaz sobre cartaz

Seis cartazes colados um em cima do outro (`widgets/onboarding/`). Avançar
rasga o de cima, voltar cola de novo. Só o botão, o "Pular" e o voltar do
sistema trocam de cartaz: arrastar a tela não faz nada.

- **Nada chapado.** Todo fundo é papel impresso, e toda foto é retícula de duas
  tintas. As imagens saem prontas de `tool/onboarding_prints.py`; só a foto de
  evento da API é impressa no aparelho, uma vez (`HalftonePhoto`).
- **Violeta só na tinta.** `PrintInks.violet` existe dentro das fotos do
  onboarding e do Explorar. Não é cor de interface e não entra em `AppColors`.
- **Entrar é colar ou rasgar.** Papel usa `PasteIn` (encosta por um lado, deita
  e assenta) e frase usa `TearReveal`. Botão e texto corrido só surgem.
- **O tema é do papel**, não do aparelho: `PosterSheet` põe tinta clara no papel
  escuro e preta no colorido. Leia `context.colors` de dentro do `builder`.
- **Muro sem invenção.** Os cartazes da cidade são eventos reais; sem evento,
  mostram só o tipo de rolê, sem data.
- **Três lugares, uma vibe.** O quarto cartaz (`PlacesPoster`) mostra os lugares
  que combinam com o gosto marcado; com menos de seis, completa com o resto da
  cidade. Os três escolhidos ficam salvos na conta, e a vibe sai de
  `vibeOf` (`utils/vibe.dart`), a mesma conta do perfil. O logo do lugar fica
  nas cores dele: é por onde a pessoa o reconhece.
- **A caixa** (`VibeBoxPoster`) só abre no toque e só aparece para quem escolheu
  os três. Uma linha do tempo só, descrita no topo do arquivo. Vibe nova em
  `Vibe` já funciona nela, com cor e mascote.
- **"Reduzir movimento"** troca o cartaz inteiro na hora, e a caixa já abre
  revelada.

---

## 6. Componentes — `lib/widgets/`

| Componente | Onde | Variantes |
|---|---|---|
| `VibesterButton` | `buttons/` | `primary` `accent` `outline` `inverse` `ghost` × `idle` `loading` `success` `error` |
| `FitText` | `common/` | todo título, nome e rótulo em Anybody: ajusta a largura da letra ao espaço |
| `BlockTitle` | `common/` | título de bloco dentro da tela; `muted` para grupo de lista; `count` à direita |
| `VibesterTabs` | `common/` | abas de largura igual, com contagem (busca, salvos, conexões, lugar) |
| `showVibesterConfirm` | `common/` | pergunta antes de sair, bloquear ou excluir; `destructive` tira o âmbar do botão |
| `VibesterTag` | `common/` | `onPhoto` `outline` `brand` ("Começa em 2h") `live` (só "Rolando") |
| `VibesterChip` / `VibesterChipRail` | `common/` | filtro selecionável: rótulo em Anybody 14, contador em Inter. Selecionado, passa de contorno a preenchido, a largura não muda e o leitor de tela anuncia a seleção |
| `VibesterImage` | `common/` | rede, arquivo, asset — com esqueleto e placeholder próprios |
| `VibesterSkeleton` / `VibesterSkeletonLines` | `common/` | carregamento |
| `VibesterState` / `.error` | `common/` | vazio e erro; o texto segue o §11 |
| `SectionHeader` | `common/` | abertura de seção: título, "Ver tudo" e, se preciso, uma frase |
| `ScreenHeader` | `common/` | topo de tela secundária (substitui `AppBar`): voltar, título na largura toda e `subtitle` |
| `StatusBarSliver` / `StatusBarCover` | `common/` | nada rola por trás do relógio: o primeiro em lista com filtro fixo, o segundo em tela que abre com foto |
| `VibesterSearchField` | `common/` | busca |
| `PrimaryTextField` | `text-field/` | campo de formulário |
| `SettingsRow` / `SettingsGroupLabel` | `common/` | telas de ajuste |
| `EventPosterCard` | `cards/event/` | `hero` `compact` `wide` |
| `PlaceTile` | `cards/place/` | `rail` `row` |
| `PublicationCard` | `cards/feed/` | post do feed |
| `UserRow` | `cards/users/` | uma pessoa numa lista (busca, seguidores, seguindo) — leva ao perfil |
| `ProfileCounters` | `cards/users/` | posts / seguidores / seguindo; os dois últimos abrem a listagem de gente |
| `VibeCard` | `cards/users/` | a vibe da pessoa no perfil: cor, cena e mascote próprios, com o nome em Anybody 16. Faixa baixa (76 no mínimo, cresce com a fonte), com o mascote inteiro dentro |
| `TodayTop` | `today/` | topo da aba Rolês, em dois desenhos sorteados por abertura: `banner` (o mascote atrás de uma faixa com a resposta) e `call` (ele fala num balão que abre um rolê) |
| `LikeHeart` | `motion/` | coração de curtida que anima quando `liked` muda (estouro ao curtir, recuo ao descurtir) — use em todo botão de curtir |
| `DoubleTapLike` | `motion/` | toque duplo na mídia do post: só curte, com coração grande no centro |
| `AppCamera` | `media/camera/` | câmera do app: preview, flash, lente, zoom, foco e todos os estados (sempre no tema escuro) |
| `MediaPreview` | `media/` | revisão da foto antes de usar (câmera e galeria) |
| `showMediaSourceSheet` | `media/` | escolha câmera × galeria |
| `ShutterButton` / `MediaRoundButton` | `media/` | obturador e botões redondos sobre foto |
| `VibesterNavbar` | `navigation/` | navegação principal — ver §10 |

Legado mantido como fachada fina sobre `VibesterButton`: `PrimaryButton`,
`SecundaryButton`, `TertiaryButton`. **Em tela nova, use `VibesterButton`.**

---

## 7. Movimento — `lib/theme/app_motion.dart`

Já existia e continua valendo. Hierarquia por peso da interação:

```text
micro  140ms  → botão, ícone, toggle
ui     280ms  → card, navegação, sheet, filtro
expressive 550ms → hero, celebração
rip    720ms  → um cartaz inteiro rasgado, só no onboarding
700ms         → o mascote chega e fala, ao entrar em Rolês (`TodayEntrance`)
2,8s          → a caixa da vibe, uma vez na vida (`VibeBoxPoster.openDuration`)
```

Entrada (350ms) mais expressiva que saída (180ms). Springs reais
(`springPress`, `springBouncy`) para toque e entrada. Transições de rota em
`theme/vibester_page_route.dart`: `vibesterSlideRoute` (tela secundária),
`vibesterFadeRoute` (contexto amplo), `vibesterDetailRoute` (detalhe,
acompanhado de `Hero`).

Toda animação respeita "reduzir movimento" do sistema via
`context.adaptiveMotion(...)` / `context.reduceMotion`.

**Regra:** animação que não cumpre feedback, hierarquia, navegação,
continuidade, descoberta ou personalidade — sai. Sem loops infinitos de fundo.

**Fala digitada** (`TypedText`, `TypedFitText`, em `today/`): só a frase do
mascote na aba Rolês. A caixa nasce do tamanho final, o leitor de tela recebe a
frase inteira uma vez, e título, data e nome de rolê nunca são digitados.

---

## 8. Não fazer

- Trocar a paleta ou hardcodar hex novo.
- Anybody em texto corrido ou em minúscula; `toUpperCase()` no conteúdo.
- Rótulo miúdo em maiúscula espaçada, em qualquer fonte.
- Rasgar foto de gente, de post ou de estabelecimento (ver §5).
- Sticker ou rabisco sem função.
- Card dentro de card dentro de card.
- Largura fixa em pixel (ex.: `SizedBox(width: 350)`) — quebra em tela estreita.
- `BackdropFilter`/blur em lista rolável.
- Alvo de toque menor que 44px.
- Estado comunicado **só** por cor.
- `Colors.white` sobre preenchimento de marca — use `onFill`/`onAmbar`/`onBrasa`.
- `late final` com inicialização na declaração para `AnimationController`/
  `TabController` usados só em alguns caminhos de build: se o build nunca tocar
  no campo, o `dispose()` acaba criando o Ticker sobre uma árvore já
  desativada. Inicialize no `initState`.
- **Dado inventado**: contador, avaliação, oferta, seguidor ou review que a API
  não devolveu. Se não há dado, a seção não aparece.
- Texto que soa como sistema, e piada em botão, erro ou zona séria (ver §11).

---

## 9. Testes

`flutter test` cobre o sistema em seis frentes:

| Arquivo | O que garante |
|---|---|
| `test/theme/palette_test.dart` | os seis tokens de marca não mudaram de valor, e o tema expõe Inter + `AppColors` |
| `test/utils/event_time_test.dart` | a leitura temporal do evento (é hoje? já começou? falta quanto?) e a formatação de distância |
| `test/utils/voice_test.dart` | nenhum texto de `lib/` usa as frases proibidas mais comuns, e a fala do mascote cabe em 18 caracteres (§11) |
| `test/widgets/fit_text_test.dart`, `shared_pieces_test.dart` | o título nunca passa da largura, nem em fonte aumentada; abas, blocos, rasgo e confirmação |
| `test/widgets/components_test.dart` | cada componente do DS: variantes, estados, alvo de toque de 44px, contraste de `onFill` e o texto que acompanha a cor |
| `test/screens/screens_render_test.dart` | **toda** tela do app montada em 320/390/600px e nos dois temas |

A bateria de telas é o QA visual automatizado: em debug, o Flutter reporta
estouro de layout e sliver inválido como erro do framework, e o teste reprova.
Foi ela que pegou, entre outros, o `layoutExtent exceeds paintExtent` da régua
fixa da Home e o crash de `TabController` ao sair do detalhe de um lugar que
falhou ao carregar.

Ao mexer numa tela, rode `flutter analyze && flutter test` — os dois passam
limpos hoje.

---

## 10. Navbar — `lib/widgets/navigation/`

Uma barra presa embaixo, só com ícones, na cor da tela. Fundo chapado e um fio
em cima; sem desfoque, sombra ou grão, então rolar uma lista por baixo dela não
custa nada a mais.

| Arquivo | Papel |
|---|---|
| `navbar_tokens.dart` | toda medida e tempo |
| `navbar_icons.dart` | os oito ícones (Phosphor, licença MIT) |
| `navbar_pressable.dart` | o toque e o nome para o leitor de tela |
| `navbar_item.dart` | um destino: ícone ou foto, estado atual, ponto de não lidas |
| `navbar_center_action.dart` | publicar |
| `vibester_navbar.dart` | monta a fileira e é o que as telas usam |

**Medidas.** Cinco vagas iguais numa fileira de 52, com ícones de 28. Embaixo
vem a área do sistema: os ícones descem 8 sobre a linha de gestos, que ocupa só
o pé dela, e respeitam por inteiro a barra de três botões do Android
(`NavbarTokens.bottomSpace`). No iPhone dá 78 no total.

**Destino atual.** O traço vira ícone cheio, na cor do texto. A lupa não tem
versão cheia e só muda de cor. Em Você entra a foto do perfil, que ganha um
anel quando é o atual; sem foto, vale o ícone de pessoa. O âmbar é só do botão
de publicar, e a brasa, do ponto de não lidas em Rolês. O número fica no sino.

**Movimento.** O desenho encolhe no toque e o ícone enche em 200ms. Ao arrastar
a tela para o lado não há animação: o ícone de saída esvazia e o de chegada
enche na medida do dedo (`dragPosition`). No scroll a barra desliza para fora e
volta ao subir, ou sozinha quando a lista na tela está no topo. Por isso o
aviso de lista vazia também precisa rolar. "Reduzir movimento" troca tudo na
hora.

**Acessibilidade.** Sem nomes na tela, o leitor de tela é o único lugar em que
eles existem: cada vaga tem `Semantics` com nome, estado e, em Rolês, quantas
notificações há. O alvo de toque é a vaga inteira, inclusive a de publicar.

**Ícone novo.** A fonte `NavbarIcons` é do app e só tem o que a barra usa.
`tool/navbar_icons.py` explica como acrescentar um. Um destino precisa das duas
versões da Phosphor, `bold` e `fill`.

---

## 11. Voz

O app fala como um **amigo engraçado**: leve e provocador, sem palavrão, drama
ou deboche. Vale para todo texto das telas do app. Push, e-mail, landing page,
Termos, Política de Privacidade e textos de permissão do iOS ficam de fora.

`test/utils/voice_test.dart` lê os textos de `lib/` e reprova "não foi
possível", "ocorreu um erro", "com sucesso", "no momento", "tente novamente",
"assim que existirem", "erro ao", "estabelecimento" e "publicação", além de
fala do mascote com mais de 18 caracteres. O resto deste guia depende de quem
escreve e de quem revisa.

### Quem fala

- **O app** usa "você" e "a gente", nunca "eu".
- **O mascote** usa "eu", e só no topo de Rolês.
- **A pessoa** fala no botão que expressa a vontade dela: "Vou nessa" pode.

### Princípios

| Princípio | Assim | Assim não |
|---|---|---|
| Fala, não redige | Não deu pra abrir o mapa | Não foi possível abrir o mapa |
| Fato primeiro, cutucada depois | Esse lugar não tem nada marcado. Tá fazendo suspense. | SOCORRO, cadê os rolês?? |
| Uma graça por tela, nunca no botão | Tentar de novo | Dá um help |
| Provoca a situação, não a pessoa | Hoje tem, viu? | Vai ficar em casa de novo? |
| Só diz o que sabe | O mais cheio agora | O melhor rolê da cidade |

### Onde entra graça

- **Entra:** vazio, fim de lista, celebração e um ou outro subtítulo.
- **Não entra:** botão, erro, validação, permissão, espera, leitor de tela e
  zona séria.

**Nunca, em lugar nenhum:** incentivar bebida, brincar com dirigir, pressionar
para sair, cobrar ausência, comentar corpo, palavrão.

### Zona séria

Denúncia, bloqueio, moderação, automutilação, exclusão de conta, senha, código,
suspensão, pagamento, idade mínima, termos e privacidade.

Ali não há piada, gíria, emoji, exclamação nem mascote, e clareza vale mais que
o limite de tamanho.

### Vocabulário

| Use | Não use |
|---|---|
| rolê | evento |
| lugar | estabelecimento |
| post | publicação, registro |
| salvar | favoritar |
| Ajustes | Configurações (salvo as do aparelho) |

- **Proibidas:** "não foi possível", "ocorreu um erro", "com sucesso", "no
  momento", "tente novamente", "assim que existirem", "explore", "descubra",
  "conecte-se", "experiência", "incrível", "imperdível".
- **Verbo no jeito falado:** "tenta", "confere", "escolhe". "Pra", "tá" e "tô"
  valem; "vc", "pq" e "mt" não.
- **Gíria:** no máximo uma por frase, só as que duram e valem no país todo. Sem
  meme.
- **Gênero:** reescreva para não marcar o de ninguém.
- **Pontuação:** título e botão sem ponto final. Sem travessão. Uma exclamação
  por tela. Emoji só nos filtros.

A regra é do texto que a pessoa lê. Nome de classe, campo e rota no código
continua como está.

### Erro

```text
Não deu pra [ação]. [O que fazer].
[Coisa] não carregou. [O que fazer].
```

### Tamanho máximo

| Texto | Caracteres |
|---|---|
| Fala do mascote | 18 |
| Botão | 20 |
| Título | 24 |
| Validação | 45 |
| Aviso rápido | 70 |
| Mensagem | 90 |

### O que não pode mudar

Alguns textos são chave ou compromisso. Trocar um deles quebra o app ou uma
exigência, mesmo que a frase fique melhor. Caminhos a partir de `lib/`.

| Texto | Motivo |
|---|---|
| Rótulos em `models/user/interest_model.dart`, `models/place/place_category_covers.dart` e `utils/category_label.dart` | são usados em filtro e busca |
| Padrões de `models/event/event_model.dart` | entram no dado |
| `contains('already liked')`, `contains('409')` e o prefixo `'Exception: '` | o código compara esses textos |
| O "se" ao recuperar a senha ("Se esse e-mail tiver conta aqui…") | o condicional evita revelar quem tem conta |
| Prazo de 24 horas, anonimato da denúncia e lista do que some ao excluir a conta | exigência das lojas e clareza |
