# Feed novo

Foto e pessoa na frente, marca discreta, e informação útil entre os posts. A
vontade de rolar vem do ritmo: a próxima coisa aparece cortada no pé da tela.

## O que tem

- **Post.** Avatar, @, lugar e distância, foto grande, curtida, hora e legenda.
  Tocar na foto abre o post em 4:5.
- **Mais gente por lá.** Outros posts do mesmo lugar, da mesma carga.
- **Frase.** "Você curte bares. A 10 m dali fica MPB Rock Bar."
- **Escolha.** "Sentar ou dançar?" para quem marcou Bares e Baladas; para outros
  pares, os nomes dos dois interesses.
- **Rolê.** Um evento que começa em até 24 horas, ou que está rolando.
- **Sugestão.** Um lugar pelas fotos de quem postou de lá.
- **Fim.** "É isso por agora" e o caminho para a aba Rolês.

"A cidade agora" foi retirada.

## Regras

1. Toda recomendação vem de um interesse marcado no onboarding
   (`utils/interest_match.dart`). Na dúvida, não recomenda. Quem não marcou
   nada, ou só marcou algo sem lugar cadastrado, vê só posts.
2. Pelo menos dois posts entre uma recomendação e outra
   (`FeedComposer` em `utils/feed_mix.dart`).
3. Sem dado, não aparece. Nada é inventado nem estimado.
4. O que já está na tela não muda de lugar quando chega dado novo.
5. Distância só com a localização já liberada; o feed nunca pede permissão.
6. Pessoa bloqueada some também da fileira e da sugestão.
7. A telemetria registra a posição vista, contando os posts da fileira.

As regras valem para as recomendações. Os posts vêm na ordem do feed-service,
que não conhece os interesses: eles ficam só no aparelho.

## Pendências fora do app

- **Interesses no servidor.** Sem isso o feed-service não ordena posts por eles.
- **Parques e Carros.** Nenhum lugar cadastrado atende a esses interesses.
- **Movimento.** Os níveis em produção são de junho e julho de 2026, então o
  feed não diz se um lugar está cheio.
- **Capas dos lugares.** Em 30/12/2026, as 20 `bannerUrl` respondiam 404.
- **Avaliações.** `qtdAvaliacoes` vem 0 em todos; o feed mostra só a nota.
- **Salvar lugar.** `PlaceListProvider.toggleFavorite` só muda a memória do app.
