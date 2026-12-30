# Plano: a tipografia nova no app

Leva para o Flutter a letra aprovada na rodada 2 do design. A troca de fonte é
o centro do trabalho; o resto entra aos poucos, depois.

Branch: `feature/mobile-nova-tipografia`, só local até a revisão. Push na `main`
publica em produção.

---

## O que entra e o que fica de fora

| Ponto | Decisão |
|---|---|
| Tipografia | Troca completa: **Anybody** nos títulos, nomes, botões e números; **Inter** no resto. Corpos maiores, nada abaixo de 13 |
| Papel rasgado | Só no **topo do evento** (o Explorar trocou o rasgo por retícula, `HalftonePhoto`), com transição macia entre a foto e a fibra |
| Fotos de gente e de lugar | Inteiras, com o canto de hoje: feed, grade, perfil, estabelecimento, galeria |
| Forma | Cantos de hoje (`AppRadius`). Nada de redesenho quadrado |
| Navbar | Fora deste plano. Foi refeita à parte, só com ícones: `DESIGN_SYSTEM.md` §10 |
| Espaçamento | Só onde a letra nova pede, sempre com `AppSpacing` |
| Cor | Paleta intocada. Âmbar é a ação; brasa é o agora, cheio e lotado |
| Mascote e logotipo | Os arquivos oficiais, sem alteração |
| Dados | Nenhuma informação nova que a API não devolve (ex.: "medido às 22h") |

---

## Regras de aplicação

Estão no `DESIGN_SYSTEM.md` §3 e §5. As quatro que mais erram:

1. Token em Anybody só dentro de `FitText`, com o texto em caixa normal.
2. Sem linha miúda acima do título. Informação que vale vira frase embaixo.
3. Texto que informa usa `textPrimary`, `textSecondary` ou `textMuted`; nunca
   `textDisabled`.
4. Texto colorido usa `accentText` ou `liveText`, por causa do tema claro.

---

## Fase 0. Base

Uma pessoa só, antes de dividir: todas as telas dependem daqui.

- [x] Arquivos de fonte e `pubspec.yaml`. A Anybody vai recortada para o que o
  app usa e com a métrica centralizada na maiúscula, para o texto já nascer no
  meio do botão.
- [x] `app_typography.dart`: tokens novos.
- [x] `FitText`: ajusta a largura da letra ao espaço, quebra entre palavras e só
  depois diminui o corpo.
- [x] `TornEdge`: papel rasgado com a foto se desfazendo na fibra.
- [x] Peças comuns: cabeçalhos, botão, chip, etiqueta, adesivo, campo, estado
  vazio, linha de ajuste, linha de pessoa, contadores, lotação, card de rolê e
  de lugar.
- [x] Peças novas usadas por várias telas: `BlockTitle`, `VibesterTabs`,
  `showVibesterConfirm`.
- [x] Datas, horas e distâncias em frase: `Hoje`, `21h30`, `há 6 min`, `850 m`.

## Fase 1. Telas, em dez partes

Cada parte tem arquivos próprios. Ninguém mexe no arquivo do outro nem na base.

### 1. Apresentação e tela inicial
`screens/onboarding/`, `widgets/onboarding/`, `screens/home/initial_screen.dart`,
`widgets/common/legal_link.dart`

- Sai a linha "01 — O CORRE" acima de cada título.
- Título de duas ou três linhas, cada uma ocupando a largura, a última em âmbar.
- "1 de 4" no lugar de "01 / 04"; "Pular" em caixa normal.
- Ilustrações: rótulos em adesivo, sem rasgo de papel.
- Tela inicial: "A cidade" e "tá rolando" em duas linhas de largura cheia.

### 2. Entrar, criar conta e recuperar senha
`screens/register/`, `widgets/common/terms_consent_field.dart`

- "Esqueci minha senha", "Reenviar código em 42 s" e "Código inválido ou
  incompleto" em frase.
- Prévia do usuário vira ajuda do campo: "Seu usuário vai ser @evy.martns".
- Caixas de código com número grande, ocupando a largura toda.

### 3. Rolês
`screens/home/today_screen.dart`, `screens/places/hot_places_screen.dart`,
`screens/events/event_list_screen.dart`

- Manchete em duas linhas: "O que tem" menor, "hoje?" grande em âmbar.
- Data, cidade e "2 rolês acontecendo agora" em frase.
- Avisos de localização com botão de verdade.
- Agenda: dia da semana como título de grupo.

### 4. Explorar
`screens/explore/explore_screen.dart`

- Título na largura toda; abas com contagem; títulos de bloco.
- Categorias com nome grande e foto em **retícula**.
- Resultado de rolês com a miniatura em **retícula**.

### 5. Evento
`screens/events/event_detail_screen.dart`, `widgets/cards/users/map_event.dart`,
`widgets/cards/event/review_card.dart`

- Foto do topo com **papel rasgado** embaixo e o nome na largura toda sobre ela.
- "Quando", "Hora" e "Onde" em frase.
- "Line-up", "O que rola", "Onde é" e "Quem faz" como títulos de bloco.
- "Vou nessa" em âmbar: é a ação da tela.

### 6. Lugar
`screens/places/place_detail_screen.dart`, `place_ambience_gallery_screen.dart`,
`favorite_places_screen.dart`, `screens/highlights/property_highlights_screen.dart`,
`widgets/cards/highlights/highlights_card.dart`

- Foto e logotipo inteiros, sem rasgo.
- Nome grande; nota, avaliações e preço como número e legenda.
- "Seguir" e "Como chegar" em tamanho de botão.

### 7. Feed e publicação
`screens/feed/feed_screen.dart`, `widgets/cards/feed/`,
`widgets/cards/highlights/post_detail_screen.dart`,
`widgets/media/post_media_carousel.dart`, `widgets/safety/`,
`widgets/cards/users/`: só `like` e afins

- Foto inteira, sem rasgo.
- Autor, lugar e legenda maiores; "há 6 min" em frase.
- Folhas de opções e de denúncia com título grande.
- Fim do feed: "Você viu tudo" e "Vai sair de casa".

### 8. Publicar
`screens/feed/new_publication_screen.dart`, `screens/media/`, `widgets/media/`
(menos o carrossel), `utils/location_picker.dart`

- "Novo rolê", "Toca pra escolher foto ou vídeo", "Legenda" com o contador.
- Câmera, prévia e folha de origem na letra nova.
- "Onde foi?" com título e linhas grandes.

### 9. Você e outras pessoas
`screens/user/`, `widgets/cards/users/editing_avatar.dart`,
`widgets/media/profile_photo_viewer.dart`

- Nome em duas linhas ao lado da foto; @ em texto comum.
- "Seus registros 6" no lugar de "SEUS REGISTROS 06".
- Conexões com as mesmas abas da busca.

### 10. Ajustes, salvos e novidades
`screens/settings/`, `screens/saved/saved_screen.dart`,
`screens/notification/notifications_screen.dart`,
`widgets/cards/notification/notification_card.dart`,
`screens/events/favorites_events_screen.dart`

- Títulos de grupo apagados, linhas em 17.
- "Não informado" no lugar do traço; nascimento em `14/03/2004`.
- Novidades: "Novas" e "Já vistas", com "há 4 min".

## Fase 2. Juntar e conferir

- [x] Juntar as dez partes e apagar os nomes antigos (`mono*`): o analisador
  aponta quem sobrou.
- [x] Rever cada tela no escuro, no claro, em 320 px e com fonte aumentada
  (356 cenas).
- [x] `flutter analyze` limpo e a suíte inteira passando (452 testes).

## Fase 3. Rodar

- [x] Compilar e abrir no emulador, entrar na conta e passar pelas telas.

Feito no simulador do iPhone 16e, logado pela API local, porque a sessão antiga
tinha vencido e a senha é de quem usa:

```bash
python3 tool/api_local.py
flutter run --dart-define=VIBESTER_API=http://localhost:8787
# entrar com o seu usuário e qualquer senha de 8 caracteres
```

Sem o `--dart-define` o app fala com produção. O simulador não tem câmera: o
visor e a gravação só foram conferidos por cena, falta ver num aparelho.

### Consertado no caminho

- Horário dos eventos saía 3h adiantado (UTC sem converter); a data do post, no
  dia seguinte.
- Categoria crua da API (`night_club`, `MUSIC`) virou "Balada" e "Música", e os
  filtros passaram a achar esses itens.
- Filtro de Rolês, abas do lugar e texto do evento paravam atrás do relógio.
- Gravando vídeo, o visor dava lugar a "Abrindo a câmera".
- A foto não preenchia o quadro em "Novo rolê".
- O leitor de tela falava duas vezes o rótulo dos botões.

---

## Pronto quando

- Nenhum texto cortado, sobreposto ou com reticências onde o nome cabia
  estreitando.
- Nenhum rótulo miúdo em maiúscula espaçada.
- Escuro e claro legíveis; 320 px e fonte a 135% sem estouro.
- Alvo de toque de 44 px mantido.
- Comportamento, navegação e chamadas de API iguais aos de antes.

---

## Depois

Ficou combinado entrar aos poucos. Já desenhado e fora desta entrega:

- Cantos retos em cartões, botões e campos.
- Retícula nos cartazes da aba Rolês (`EventPosterCard.halftone`, desligado).
- Hora da medição de lotação ("às 22h"): a API ainda não devolve.
- Colagem de fotos na apresentação e na tela inicial.
- Reenviar o código na confirmação de e-mail e erro de login junto do campo.
- Mapa desenhado no detalhe do evento.
- Inicial do nome em quem não tem foto.
