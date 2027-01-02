# Nova voz do app

Status: concluído. Falta a conferência completa no aparelho
Aprovado em: 01/01/2027, com as quatro recomendações de "Perguntas em aberto"

## Problema e resultado esperado

Parte das frases do app soa escrita por máquina: explica a interface, repete fórmulas e fala como sistema. O resultado esperado é uma voz única, jovem e bem-humorada em todas as telas do app, com um guia escrito para que as próximas telas nasçam com ela.

Decidido pelo dono em 01/01/2027:

- **Alcance:** só as telas do app.
- **Humor:** "amigo engraçado". Leve e provocador, sem palavrão, drama ou deboche.
- **Quem fala:** o app, como um amigo. O mascote fala em primeira pessoa só onde já fala hoje, no topo de Rolês.

## Fora do escopo

- Push, e-mails, landing page e qualquer arquivo de `apps/services`.
- Layout, navegação, ilustrações e poses novas do mascote.
- Rótulos de interesses e de categorias, que funcionam como filtro.
- Textos de permissão do iOS (`Info.plist`), Termos e Política de Privacidade.
- Camada de tradução (i18n).

## Como é hoje

Caminhos relativos a `apps/mobile/lib/`.

- Os textos ficam soltos nas telas; não há camada central.
- Erros têm cinco vozes: "Não foi possível" (54 linhas), "Erro ao…" (45 linhas), "Não deu pra", "Não deu certo agora" e "Deu ruim" (`widgets/common/vibester_state.dart:55`).
- Quatro telas vazias repetem o molde "Quando você/alguém…, aparece aqui": `screens/saved/saved_screen.dart:128`, `screens/settings/blocked_accounts_screen.dart:130`, `screens/notification/notifications_screen.dart:124`, `screens/user/follow_list_screen.dart:273`.
- Um conceito tem vários nomes: rolê/evento, lugar/estabelecimento/local, post/publicação/registro, Ajustes/Configurações.
- "Seguir" e salvar um lugar são a mesma função: os dois botões chamam `toggleFavorite` (`screens/places/place_detail_screen.dart:257`, `widgets/feed/place_spotlight_view.dart:213`).
- O app mostra a mensagem do servidor em erro 4xx (`service/api_error.dart:34-38`).

### O que não pode mudar

| Texto | Motivo |
| --- | --- |
| Rótulos em `models/user/interest_model.dart:16-22`, `models/place/place_category_covers.dart:8-13`, `utils/category_label.dart` | São usados em filtro e busca |
| Padrões de `models/event/event_model.dart:58-60` | Entram no dado |
| `contains('already liked')`, `contains('409')` e o prefixo `'Exception: '` | O código compara esses textos |
| "Se esse e-mail tiver conta aqui…" (recuperar senha) | O condicional evita revelar quem tem conta |
| Prazo de 24 horas, anonimato da denúncia, lista do que some ao excluir a conta | Exigência das lojas e clareza |

## Decisão

Trocar os textos no próprio lugar, com um guia e um teste que barra a volta das frases proibidas.

- **Por que não criar i18n agora:** o app só existe em pt-BR. Extrair todas as strings aumentaria muito a mudança sem efeito para quem usa.
- **Por que não só as piores frases:** as inconsistências continuariam e a voz não pareceria uma só.

Não houve consulta ao software-architect: não há contrato, evento, dado novo nem outro serviço envolvido.

### Guia de voz

Entra como seção nova em `apps/mobile/DESIGN_SYSTEM.md`.

**Quem fala.** O app usa "você" e "a gente", nunca "eu". O mascote usa "eu", só no topo de Rolês. Botão que expressa a pessoa ("Vou nessa") pode usar "eu".

| Princípio | Assim | Assim não |
| --- | --- | --- |
| Fala, não redige | Não deu pra abrir o mapa | Não foi possível abrir o mapa |
| Fato primeiro, cutucada depois | Esse lugar não tem nada marcado. Tá fazendo suspense. | SOCORRO, cadê os rolês?? |
| Uma graça por tela, nunca no botão | Tentar de novo | Dá um help |
| Provoca a situação, não a pessoa | Hoje tem, viu? | Vai ficar em casa de novo? |
| Só diz o que sabe | O mais cheio agora | O melhor rolê da cidade |

**Onde entra graça:** vazios, fim de lista, celebração e um ou outro subtítulo. **Onde não entra:** botão, erro, validação, permissão, espera, leitor de tela e zona séria.

**Zona séria (S):** denúncia, bloqueio, moderação, automutilação, exclusão de conta, senha, código, suspensão, pagamento, idade mínima, termos e privacidade. Sem piada, gíria, emoji, exclamação ou mascote.

**Nunca:** incentivar bebida, brincar com dirigir, pressionar para sair, cobrar ausência, comentar corpo, palavrão.

**Vocabulário**

- Use rolê (não evento), lugar (não estabelecimento), post (não publicação ou registro), salvar (não favoritar) e Ajustes (não Configurações, salvo as do aparelho).
- Proibidas: "não foi possível", "ocorreu um erro", "com sucesso", "no momento", "tente novamente", "assim que existirem", "explore", "descubra", "conecte-se", "experiência", "incrível", "imperdível".
- Verbo no jeito falado: "tenta", "confere", "escolhe". "Pra", "tá" e "tô" valem; "vc", "pq" e "mt" não.
- No máximo uma gíria por frase, só as que duram e valem no país todo. Sem meme.
- Reescrever para não marcar gênero.
- Emoji só nos filtros. Título e botão sem ponto final. Sem travessão. Uma exclamação por tela.

**Fórmula de erro:** "Não deu pra [ação]. [O que fazer]." ou "[Coisa] não carregou. [O que fazer]."

**Tamanho máximo em caracteres:** fala do mascote 18, botão 20, título 24, validação 45, aviso rápido 70, mensagem 90. Na zona séria, clareza vale mais que o limite.

### Trocas

(S) zona séria. (D) depende de decisão em "Perguntas em aberto". A barra marca quebra de linha. (*) ajustada na revisão, depois da aprovação: a versão anterior dizia algo falso, repetia a mensagem vizinha ou punha a graça antes do fato.

#### Bloco A: entrada, cadastro, login e senha

| # | Onde | Antes | Depois |
| --- | --- | --- | --- |
| 1 (D) | `screens/home/initial_screen.dart:142-149` | A noite é / logo ali | Qual a boa / de hoje? |
| 2 | `initial_screen.dart:183` | Começar agora | Criar conta |
| 8 | `screens/register/register_screen.dart:140` | Leva um minuto. | Mais rápido que escolher a roupa. |
| 9 | `register_screen.dart:164` | Informe seu nome de usuário | Faltou o nome de usuário |
| 10 | `register_screen.dart:167` | O nome de usuário não pode conter "@" | Aqui vai sem "@" |
| 11 | `register_screen.dart:171` | Use só letras minúsculas e sem acento | Só letra minúscula, sem acento |
| 12 | `register_screen.dart:203`, `recover_password_screen.dart:107` | Informe seu e-mail | Faltou o e-mail |
| 13 | `register_screen.dart:206`, `recover_password_screen.dart:110` | Esse e-mail não parece válido | Confere o e-mail, tem algo errado |
| 14 | `register_screen.dart:220` | Informe sua data de nascimento | Faltou a data de nascimento |
| 15 | `screens/register/login_screen.dart:156` | Bem-vindo / de volta | Olha quem / voltou |
| 16 | `login_screen.dart:175` | Informe seu e-mail ou usuário | Faltou o e-mail ou usuário |
| 17 (S) | `login_screen.dart:191` | Informe sua senha | Faltou a senha |
| 18 (S) | `login_screen.dart:124` | Não foi possível entrar. Confere seus dados. | Não deu pra entrar. Confere o usuário e a senha. |
| 19 | `login_screen.dart:252-255` | Ainda não tem conta? Criar agora | Primeira vez aqui? Criar conta |
| 20 | `screens/register/email_confirm_screen.dart:109` | Erro ao entrar após confirmação. Faça login manualmente. | E-mail confirmado. Agora entra com a sua senha. |
| 21 (S) | `email_confirm_screen.dart:157` (e `service/user/user_service.dart:299`, no bloco 0) | Código inválido ou expirado | Código errado ou vencido. Confere no seu e-mail. (ajustada na execução: não existe reenvio na confirmação de e-mail) |
| 22 (S) | `email_confirm_screen.dart:305` | Código inválido ou incompleto | Confere o código: são 6 números |
| 23 | `email_confirm_screen.dart:316` | Verificar e-mail | Confirmar e-mail |
| 24 (S) | `screens/register/recover_password_screen.dart:79` | Recuperar / acesso | Esqueceu / a senha? |
| 25 (S) | `recover_password_screen.dart:90` | Informe o e-mail da sua conta. A gente manda um código de 6 dígitos pra você criar uma senha nova. | Coloca o e-mail da sua conta. A gente manda um código de 6 números pra criar outra senha. |
| 26 (S) | `screens/register/reset_password_screen.dart:188` | Se houver conta com esse e-mail, o código chegou em {e-mail}. | Se esse e-mail tiver conta aqui, o código chega em {e-mail}. |
| 27 (S) | `reset_password_screen.dart:116` | Senha redefinida. Entra com a nova senha. | Senha trocada. Agora entra com a nova. |
| 28 (S) | `reset_password_screen.dart:327` | Redefinir senha | Salvar nova senha |

#### Bloco B: onboarding e vibe

| # | Onde | Antes | Depois |
| --- | --- | --- | --- |
| 3 | `widgets/onboarding/onboarding_posters.dart:268`, `screens/user/user_interests_screen.dart:93` | Pode escolher depois | Dá pra escolher depois |
| 4 | `onboarding_posters.dart:337` | Seu rolê / começa aqui | O que tem / perto de você? |
| 5 | `onboarding_posters.dart:344` | Com a sua localização, a gente mostra o que tá perto. | A gente usa sua localização pra mostrar o que tá perto. |
| 6 | `onboarding_posters.dart:357` | Começar a explorar | Continuar |
| 7 | `widgets/onboarding/places_poster.dart:105` | Desmarca um pra trocar | Tira um pra trocar (encurtada na execução: a versão original cortava em 320 e 360 px) |
| 71 | `screens/user/profile_editing_screen.dart:139` | Não foi possível atualizar o perfil. Tente novamente. | Não deu pra salvar o perfil. Tenta de novo. |
| 76 | `utils/vibe.dart:52` | Mais uma e a conta. Talvez duas. | Já tem mesa de sempre. |

Vibes sem marca de gênero (D), em `utils/vibe.dart`:

| Antes | Depois | Antes | Depois |
| --- | --- | --- | --- |
| Baladeiro | Da balada | Movido a café | À base de café |
| Raveiro | Da rave | Apelão | Modo competitivo |
| Festivaleiro | De festival | Rato de cinema | Do cinema |
| Botequeiro | De boteco | Marombeiro | Do treino |
| Bom de garfo | Garfo nervoso | Mochileiro | De mochila |

#### Bloco C: Rolês, busca, lugares e eventos

| # | Onde | Antes | Depois |
| --- | --- | --- | --- |
| 29 | `utils/today_top.dart:117` | Partiu? | Quem vai? |
| 30 | `screens/home/today_screen.dart:443` | Seu próximo rolê | Ainda hoje |
| 31 | `today_screen.dart:449`, `:915` | Dá pra se planejar | Vem aí |
| 32 | `today_screen.dart:452` | Isso é o que vem aí. | Os próximos rolês (*) |
| 33 | `today_screen.dart:453` | Isso é o que vem aí em {categoria}. | Os próximos em {categoria} (*) |
| 34 | `today_screen.dart:812` | Liga a localização pra gente mostrar o que tá acontecendo do seu lado. | Libera a localização pra ver o que tá rolando perto de você. |
| 35 | `today_screen.dart:832` | Nada cadastrado num raio de 15km por enquanto. | Nenhum lugar num raio de 15 km. (*) |
| 36 | `today_screen.dart:956` | Hoje tá quieto | Nada por enquanto |
| 37 | `today_screen.dart:958` | Nenhum evento marcado pra hoje nem pra essa semana. Dá uma olhada nos lugares em alta enquanto isso. | Nenhum rolê marcado essa semana. Até a cidade descansa. |
| 38 | `today_screen.dart:960` | Nenhum rolê de {categoria} por aqui. Tira o filtro pra ver o resto do que tá rolando. | Nada de {categoria} por aqui. Tira o filtro, vai que. |
| 39 | `today_screen.dart:1133` | Chegou até aqui. Puxa pra atualizar. | Acabou. Puxa a tela pra atualizar. |
| 44 | `screens/explore/explore_screen.dart:130` | Não foi possível buscar pessoas agora | Não deu pra buscar pessoas agora |
| 45 | `explore_screen.dart:425` | Não achamos "{busca}" em lugares, rolês ou pessoas. Tenta um termo mais curto, ou busca pela categoria. | "{busca}" a gente não conhece. Tenta só um pedaço do nome. |
| 46 | `explore_screen.dart:455` | Nenhum lugar encontrado. | Nenhum lugar com esse nome |
| 47 | `explore_screen.dart:472` | Nenhum rolê encontrado. | Nenhum rolê com esse nome |
| 48 | `explore_screen.dart:512` | Nenhuma pessoa encontrada. | Ninguém com esse nome |
| 49 | `screens/places/hot_places_screen.dart:141` | Nenhum estabelecimento cadastrado ainda. | Nenhum lugar por aqui ainda. |
| 50 | `screens/places/place_detail_screen.dart:106`, `widgets/cards/users/map_event.dart:28` | Não foi possível abrir o mapa | Não deu pra abrir o mapa |
| 51 | `place_detail_screen.dart:157` | Não foi possível carregar esse lugar. Confere sua conexão e tenta de novo. | Esse lugar não carregou. Tenta de novo. (*) |
| 52 | `screens/places/place_ambience_gallery_screen.dart:57` | Esse lugar ainda não tem fotos do ambiente. Elas aparecem aqui assim que existirem. | Nenhuma foto ainda. Esse aqui, só indo pra ver. |
| 53 | `screens/places/favorite_places_screen.dart:45`, `screens/saved/saved_screen.dart:193` | Salve os lugares que você quer acompanhar e veja o movimento deles direto daqui. | Salva um lugar e vê daqui se tá cheio. Melhor que descobrir na fila. |
| 54 (D) | `saved_screen.dart:83`, `screens/events/favorites_events_screen.dart:104` (e `tertiary_button.dart:49`, no bloco 0) | Vou ir | Eu vou |
| 55 | `saved_screen.dart:128` | Quando você confirmar presença num evento, ele fica aqui com data e hora, pra você não perder. | Tá tudo em aberto. Achou um rolê bom? Toca em "Vou nessa". |
| 56 | `favorites_events_screen.dart:61` | Confirme presença num evento e ele aparece aqui com data e hora. | Igual à 55 |
| 57 (D) | `screens/events/event_detail_screen.dart:681` | Presença confirmada | Tô dentro |
| 58 | `event_detail_screen.dart:599-600` | pessoa confirmou presença / pessoas confirmaram presença | pessoa marcou que vai / pessoas marcaram que vão (*) |
| 59 | `event_detail_screen.dart:140` | Não deu pra confirmar agora | Não deu pra salvar agora. Tenta de novo. (*) |
| 60 | `event_detail_screen.dart:273` | Ver o estabelecimento | Ver o lugar |
| 61 | `screens/events/event_list_screen.dart:173` | Esse lugar ainda não tem eventos marcados. Puxa pra atualizar em alguns minutos. | Esse lugar não tem nada marcado. Tá fazendo suspense. |
| 62 | `event_list_screen.dart:175` | Nenhum evento marcado por enquanto. Puxa pra atualizar em alguns minutos. | Nenhum rolê marcado por enquanto. Puxa a tela, vai que. (*) |
| 88 (D) | `place_detail_screen.dart:811` (e `widgets/feed/place_spotlight_view.dart`, no bloco D) | Seguir / Seguindo (em lugar) | Salvar / Salvo |

#### Bloco D: feed, publicar e câmera

| # | Onde | Antes | Depois |
| --- | --- | --- | --- |
| 40 | `screens/feed/feed_screen.dart:478` | Feed vazio | Tá vazio aqui |
| 41 | `feed_screen.dart:480` | Siga gente que sai e o rolê aparece aqui. Ou seja você a começar: publique o seu. | Ninguém que você segue postou esses dias. Alguém tem que começar. |
| 42 | `feed_screen.dart:727` | É isso por agora | Você zerou o feed |
| 43 | `screens/feed/place_publications_screen.dart:52` | Estes posts não estão mais no feed. | Esses posts saíram do feed. |
| 63 | `screens/feed/new_publication_screen.dart:200` | Não foi possível publicar agora | Não deu pra publicar. Tenta de novo. |
| 64 (S) | `new_publication_screen.dart:235` | Sua publicação foi removida por não seguir as diretrizes da comunidade. O motivo está nas notificações. | Seu post foi removido por não seguir as diretrizes da comunidade. O motivo está nas notificações. |
| 65 | `widgets/media/camera/app_camera.dart:494` | Não conseguimos acessar sua câmera. Permite o acesso pra tirar a foto aqui mesmo. | Libera a câmera pra tirar a foto por aqui. |
| 66 | `app_camera.dart:519` | Não encontramos uma câmera utilizável neste aparelho. | A gente não achou câmera nesse aparelho. |
| 67 | `service/media/media_processor.dart:134` | Não foi possível preparar a foto. Tenta com outra. | Essa foto não abriu. Tenta com outra. |
| 82 | `new_publication_screen.dart:371` | Conta como foi… | E aí, como foi? |
| 84 | `screens/highlights/property_highlights_screen.dart:176` | As publicações aparecem aqui em grade assim que existirem. | Nenhum post ainda. Tá guardando o melhor pro final. |
| 85 (S) | `widgets/cards/feed/delete_post_action.dart:31`, `:45`, `publication_card.dart:329` (e `safety_actions.dart:17`, no bloco E) | Excluir publicação? / Publicação excluída / Excluir publicação | Excluir post? / Post excluído / Excluir post |
| 86 (S) | `widgets/cards/feed/publication_card.dart:336` (e `safety_actions.dart:21`, `report_sheet.dart:119`, no bloco E) | Denunciar publicação | Denunciar post |

#### Bloco E: perfil, notificações e ajustes

| # | Onde | Antes | Depois |
| --- | --- | --- | --- |
| 68 | `screens/user/user_profile_screen.dart:206` | Seus registros | Seus posts |
| 69 | `user_profile_screen.dart:223` | Suas fotos dos rolês ficam aqui. | Nenhum post ainda. Aquela foto boa tá parada na galeria? |
| 70 | `screens/user/follow_list_screen.dart:275` | Ninguém seguido ainda. Procure gente na Busca. | Não segue ninguém ainda. Procura a galera na busca. |
| 72 | `screens/notification/notifications_screen.dart:71` | O que rolou enquanto você sumiu | Quem curtiu, comentou e te seguiu |
| 73 | `notifications_screen.dart:124` | Quando alguém curtir, comentar ou começar a te seguir, aparece aqui. | Ninguém curtiu nem comentou ainda. Posta algo e vê no que dá. |
| 74 | `widgets/cards/notification/notification_card.dart:43-49` | curtiu / comentou sua publicação (e plurais) | curtiu / comentou seu post (e plurais) |
| 75 | `screens/settings/settings_screen.dart:140` | Barras flutuantes | Esconder barras ao rolar |
| 80 (S) | `screens/settings/delete_account_screen.dart:124` | Isso apaga sua conta do Vibester para sempre. Some: | Sua conta do Vibester será apagada para sempre. Você perde: |
| 81 | `follow_list_screen.dart:273` | Quando alguém começar a seguir, aparece aqui. | Ninguém seguindo ainda. Todo mundo começa do zero. |

#### Bloco 0: textos compartilhados

| # | Onde | Antes | Depois |
| --- | --- | --- | --- |
| 77 | `widgets/common/vibester_state.dart:55` | Deu ruim | Deu erro (*) |
| 78 | `service/api_error.dart:24` | Sem conexão com o servidor. Tenta de novo em instantes. | Não deu pra conectar. Confere a internet e tenta de novo. |
| 79 | `api_error.dart:31` | Serviço indisponível no momento. Tenta de novo em instantes. | O problema é com a gente. Tenta de novo daqui a pouco. |
| 83 | `screens/home/home_screen.dart:272` | Aperte voltar de novo pra sair | Toca em voltar de novo pra sair. Já vai? (*) |
| 87 (S) | `service/safety/safety_service.dart:19`, `:27`, `:76` | Não foi possível bloquear agora / desbloquear agora / enviar a denúncia | O bloqueio não foi feito. / O desbloqueio não foi feito. / A denúncia não foi enviada. Todas com "Tenta de novo." |

#### Textos restantes

A tabela não esgota o app. Cada bloco também passa pelos demais textos dos seus arquivos e aplica o guia, em especial "Não foi possível", "Erro ao…", "publicação", "estabelecimento" e os imperativos formais. Textos que já soam bem ficam. Toda frase nova fora da tabela é listada na entrega do bloco para o dono conferir.

## Contratos e dados

| Contrato | Mudança | Afetados | Compatível? | Ordem de publicação |
| --- | --- | --- | --- | --- |
| Nenhum | — | — | Sim | Sai na próxima versão do app |

## Tarefas

Caminhos relativos a `apps/mobile/`. Cada bloco altera só os próprios arquivos e os testes indicados.

| # | Especialista | Tarefa | Arquivos | Depende de | Verificação |
| --- | --- | --- | --- | --- | --- |
| 1 | ui-engineer | Guia de voz | `DESIGN_SYSTEM.md` | — | Seção fiel a este plano |
| 2 | flutter-engineer | Bloco 0 | `lib/main.dart`, `lib/service/**` exceto `media`, `lib/providers/**`, `lib/screens/home/home_screen.dart`, `lib/widgets/{common,buttons,navigation,indicators,graffiti}/**` exceto `terms_consent_field`, `lib/utils/{external_links,relative_time}.dart`; testes `service/api_error_test`, `widgets/{components_test,shared_pieces_test}`, `publication_list_provider_test` | 1 | `flutter analyze` e testes citados |
| 3 | flutter-engineer | Bloco A | `lib/screens/register/**`, `lib/screens/home/initial_screen.dart`, `lib/widgets/common/terms_consent_field.dart`, `lib/widgets/text-field/**`; `date_picker_field_test` | 2 | Idem |
| 4 | flutter-engineer | Bloco B | `lib/screens/onboarding/**`, `lib/widgets/onboarding/**`, `lib/utils/vibe.dart`, `lib/screens/user/{user_interests,profile_editing}_screen.dart`; `onboarding_screen_test`, `vibe_card_test` | 2 | Idem |
| 5 | flutter-engineer | Bloco C | `lib/screens/home/today_screen.dart`, `lib/widgets/today/**`, `lib/utils/{today_top,event_time}.dart`, `lib/screens/{explore,places,events,saved}/**`, `lib/widgets/cards/{event,place}/**`, `lib/widgets/cards/users/map_event.dart`; `today_screen_test`, `today_top_test`, `event_time_test` | 2 | Idem |
| 6 | flutter-engineer | Bloco D | `lib/screens/{feed,media,highlights}/**`, `lib/widgets/{feed,media}/**`, `lib/widgets/cards/{feed,highlights}/**`, `lib/utils/{feed_mix,location_picker}.dart`, `lib/service/media/**`; `media_widgets_test`, `feed_mix_test` | 2 | Idem |
| 7 | flutter-engineer | Bloco E | `lib/screens/{settings,notification}/**`, `lib/screens/user/{user_profile,other_users_profile,follow_list}_screen.dart`, `lib/widgets/safety/**`, `lib/widgets/cards/{notification,users}/**` exceto `map_event`; `account_safety_screens_test`, `safety_widgets_test`, `settings_preferences_test`, `follow_list_screen_test`, `notification_card_test` | 2 | Idem |
| 8 | qa-engineer | Ajustar testes compartilhados e criar o teste que barra frases proibidas em `lib/` | `test/screens/screens_render_test.dart`, `test/widgets/delete_post_test.dart`, `test/utils/voice_test.dart` (novo) | 3 a 7 | `flutter analyze && flutter test` completo |
| 9 | product-designer | Conferir as frases no conjunto: voz, graça por tela, zona séria | Somente leitura | 3 a 7 | Critérios de aceite |
| 10 | codebase-analyst | Revisão independente, com foco em texto usado como lógica | Somente leitura | 8 | Achados tratados |
| 11 | technical-writer | Atualizar rótulos citados, inclusive nomes de abas já defasados | `APP_STORE_REVIEW_NOTES.md`, `CLAUDE.md` | 10 | Rótulos iguais aos do app |

Os blocos 3 a 7 podem rodar em paralelo. Em `today_screen_test`, as conferências de que um texto **não** aparece passariam em silêncio com a frase antiga e precisam ser atualizadas.

## Critérios de aceite

- [x] Nenhum texto visível contém "Não foi possível", "com sucesso", "no momento" ou "Tente novamente".
- [x] "Estabelecimento", "publicação" e "registros" não aparecem nas telas, fora dos documentos legais e de textos do servidor.
- [x] Toda fala do mascote tem até 18 caracteres e é verdadeira para a situação. As falas de filtro vazio seguem como estão.
- [ ] Todo botão diz a ação sozinho, e todo erro de carregamento tem saída. **Parcial:** "Bora", no onboarding, foi mantido.
- [x] A zona séria está sem piada, gíria, emoji, exclamação ou mascote.
- [x] Botão, erro, validação e permissão não têm piada.
- [x] Nenhuma frase marca o gênero de quem lê, cobra ausência, culpa ou incentiva beber.
- [x] Toda frase com graça diz o fato antes, com no máximo uma por tela, fora a fala do mascote.
- [x] Só o mascote fala em "eu", fora os rótulos em que quem fala é a pessoa.
- [x] Denunciar, bloquear e excluir conta mantêm o verbo e o lugar.
- [x] Filtros de Rolês e Busca funcionam como antes. Conferido por revisão de código e testes, não no aparelho.
- [ ] Em 320 px e com fonte aumentada, nada corta nem transborda. **Parcial:** nada transborda; há cortes, ver Validação.
- [x] Nenhum arquivo de `apps/services` foi alterado.

## Riscos e reversão

| Risco | Como tratar |
| --- | --- |
| Textos do servidor mantêm o tom antigo: avisos de moderação e erros de login, cadastro e código; há mensagens em inglês que podem aparecer | Fora do alcance decidido. Fica como próxima demanda |
| Título ou botão encolhe ou é cortado sem reprovar teste (`FitText`) | Conferência visual em 320 px |
| Trocar um texto que também é chave | Lista "O que não pode mudar" e revisão dedicada |
| Humor cansar ou não soar natural | Uma graça por tela; leitura em voz alta com 3 a 5 pessoas do público |
| Rótulo citado para a Apple mudar | Tarefa 11 |

Reversão: reverter os commits. Não há dado migrado.

## Passos manuais do usuário

- Conferir as telas principais no aparelho.
- Publicar nova versão nas lojas, com as notas de revisão atualizadas. O mobile não tem workflow de publicação.

## Perguntas em aberto

| # | Decisão | Recomendação |
| --- | --- | --- |
| 1 | Trocar "A noite é logo ali" por "Qual a boa de hoje?" na abertura | Sim |
| 2 | "Vou ir" vira "Eu vou" e "Presença confirmada" vira "Tô dentro" | Sim |
| 3 | Em lugares, "Seguir" vira "Salvar" | Sim. É a mesma função, e "seguir" fica só para pessoas |
| 4 | Vibes sem marca de gênero ("Baladeiro" vira "Da balada") | Sim |

Achado fora do escopo, não reproduzido: a tela de evento procura "409" no texto do erro (`screens/events/event_detail_screen.dart:128`), mas a mensagem do servidor parece não trazer esse número. Quem já confirmou presença poderia ver um erro ao confirmar de novo.

## Validação

| O que rodou | Resultado |
| --- | --- |
| `flutter analyze` | `No issues found!` |
| `flutter test` completo | `+620: All tests passed!` (antes da mudança: 596) |
| Trava `test/utils/voice_test.dart` contra o código antigo | 118 violações; no atual, nenhuma |
| Sondagem de 24 telas em 320x568, fonte 1x, 1,3x e 2x | Nenhum transbordo; há cortes |
| Revisão independente e conferência de voz | Ressalvas corrigidas. As correções finais passaram por análise e testes, sem segunda leitura dos revisores |

**Não rodou:** aparelho ou simulador, telas com dados reais, leitura em voz alta com o público.

**Cortes em 320 px:** já havia corte nos mesmos lugares. Em fonte 1x, as dicas de busca "Buscar lugar, rolê ou pessoa" e "Filtrar por nome ou categoria". Com fonte aumentada, também o rodapé do onboarding e alguns títulos. "Qual a boa de hoje?" encolhe mais que o título antigo em 1,3x.

### Frases criadas fora da tabela

| Tela | Antes | Depois |
| --- | --- | --- |
| Abertura | Descobre o que tá rolando agora nos bares e baladas perto de você. | Vê o que tá rolando agora nos bares e baladas perto de você. |
| Confirmar e-mail | Mandamos um código de 6 dígitos para… | A gente mandou um código de 6 números pra… |
| Nova senha | Informe a nova senha / Repita a nova senha | Faltou a nova senha / Repete a nova senha |
| Cadastro | Para criar a conta, aceite os Termos e a Política | Falta aceitar os Termos e a Política |
| Data | Complete a data / Data fora do intervalo | Completa a data / Escolhe outra data |
| Vibe vazia | Favorite lugares e vá em eventos pra descobrir. | Salva um lugar ou confirma um rolê pra saber. |
| Onboarding, lugares | Não deu pra carregar os lugares agora. Você pode favoritar depois, e a sua vibe aparece no perfil. | Os lugares não carregaram. Tenta de novo ou salva alguns depois: sua vibe aparece no perfil. |
| Interesses | selecionado(s) | escolhido(s) |
| Montar perfil | Informe um nome / Não foi possível enviar a foto agora | Faltou o nome / Não deu pra enviar a foto. Tenta de novo. |
| Confirmados | Presença confirmada (subtítulo) | Rolês que você marcou |
| Lugares cheios | Nada por aqui | Lista vazia |
| Lugar | Eventos (aba) | Rolês |
| Perfis | Lugares favoritos | Lugares salvos |
| Rolês, erro | Sem sinal por aqui (mascote) | Travou por aqui |
| Publicar | Novo rolê / Até {n} por publicação | Novo post / Até {n} por post |
| Galeria de posts | Não foi possível carregar as fotos | Os posts não carregaram. Tenta de novo. |
| Câmera, galeria | Ative o acesso às suas fotos para guardar uma cópia na galeria. | Libera o acesso às fotos pra guardar uma cópia na galeria. |
| Câmera, cópia | Não foi possível guardar uma cópia na galeria. | Não deu pra guardar a cópia na galeria. Pode seguir sem ela. |
| Câmera, permissão | Abre as configurações do aparelho pra permitir. | Libera o acesso nas configurações do aparelho. |
| Câmera, origem | Do seu rolo | Do aparelho |
| Câmera, abertura | A câmera ainda não está pronta. | A câmera ainda não tá pronta. Tenta de novo. |
| Mídia | Não foi possível preparar o vídeo / abrir o ajuste da foto / abrir suas fotos agora | Esse vídeo não abriu. Tenta com outro. / Não deu pra ajustar a foto. Tenta de novo. / Não deu pra abrir a câmera ou a galeria. Tenta de novo. |
| Post | Opções da publicação / Meus Posts | Opções do post / Seus posts |
| Feed, linha do rolê | pessoa(s) confirmada(s) | pessoa vai / pessoas vão |
| Ajustes | Informações pessoais / Mostrar meus lugares favoritos no perfil | Seus dados / Mostrar meus lugares salvos no perfil |
| Seus dados | Esses dados ainda não podem ser alterados pelo app. | Ainda não dá pra mudar esses dados pelo app. |
| Seus dados, foto | Não foi possível atualizar a foto. | Não deu pra trocar a foto. Tenta de novo. |
| Bloqueados (S) | Quando você bloquear um perfil, ele aparece aqui e dá pra desfazer quando quiser. | Você não bloqueou nenhum perfil. Se bloquear, dá pra desfazer nesta tela. |
| Excluir conta (S) | Suas publicações, fotos e vídeos / Confirme sua senha / Digite sua senha para confirmar | Seus posts, fotos e vídeos / Confirma sua senha / Faltou a senha |
| Meu perfil | Configurações / Não foi possível gerar o link agora | Ajustes / Não deu pra criar o link. Tenta de novo. |
| Outro perfil | Não deu certo agora. Tenta de novo. | Não deu pra seguir / deixar de seguir. Tenta de novo. |
| Outro perfil | Esse perfil não está disponível pra você. | Esse perfil não está disponível. |
| Outro perfil (S) | Você bloqueou este perfil. As publicações ficam ocultas enquanto o bloqueio existir. | Você bloqueou esse perfil. Os posts ficam escondidos até você desbloquear. |
| Seguidores | Conexões / Perfil não identificado | Quem segue quem / Esse perfil não carregou. Volta e abre de novo. |
| Notificações | Silêncio total | Nada de novo |
| Denúncia (S) | Quem foi denunciado não fica sabendo quem denunciou. | A pessoa denunciada não fica sabendo quem denunciou. |
| Listas de pessoas | Usuário (sem nome) | Perfil sem nome |
| Links | Este link de compartilhamento expirou ou é inválido. | Esse link venceu ou tá errado. Pede outro. |
| Links | Não foi possível abrir esse rolê / link agora. | Não deu pra abrir esse rolê. Tenta de novo ou pede outro link. / Não deu pra abrir esse link. Tenta de novo. |
| Localização | Ative a localização do seu dispositivo para usar essa função. | A localização tá desligada. Liga nas configurações do aparelho. |
| Localização | Permissão de localização negada. / …negada permanentemente. | Sem acesso à localização. Libera pra ver o que tá perto. / O acesso à localização tá bloqueado. Libera nas configurações do aparelho. |
| Erros de carregamento | Não foi possível carregar… / Erro ao buscar… | [Coisa] não carregou. Tenta de novo. |
| Erros de ação | Erro ao… | Não deu pra [ação]. Tenta de novo. |

### Pendências fora do escopo

- Textos do servidor seguem no tom antigo.
- A confirmação de e-mail não tem reenvio de código.
- O rodapé do onboarding corta com fonte aumentada.
- O botão "Salvar" de lugar ainda usa o ícone de adicionar pessoa.
- Falha na busca de pessoas pode aparecer como "não conhece"; falha ao carregar presenças, como agenda vazia.
- `apps/mobile/CLAUDE.md` tem trechos antigos sobre navegação, limite de mídias e gravação de vídeo.
