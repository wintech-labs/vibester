#!/usr/bin/env python3
"""API local para abrir o app logado sem precisar de senha.

    python3 tool/api_local.py
    flutter run --dart-define=VIBESTER_API=http://localhost:8787

No login, digite o seu nome de usuário e qualquer senha com 8 caracteres ou
mais: ela é ignorada, mas a tela confere o tamanho.
No emulador Android, troque `localhost` por `10.0.2.2`.

Vem de produção, só leitura e sem token: eventos, lugares, perfis e busca.
As datas dos eventos são trazidas para esta semana (ver AGENDA), senão a aba
Rolês fica vazia sempre que a base só tiver evento passado.

É local, de exemplo, e some quando o processo termina: login, feed, posts,
curtidas, seguir, vibes, favoritos, bloqueios, presença em evento e notificações. Nenhuma escrita
sai daqui para produção.

Só para desenvolvimento. Sem o --dart-define o app fala com produção, como
sempre.
"""

import base64
import json
import os
import re
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from collections import Counter
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

PRODUCAO = 'https://api.vibester.com.br'
PORTA = int(os.environ.get('PORTA', '8787'))
APP = Path(__file__).resolve().parent.parent
IMAGENS = [APP / 'assets' / 'img', APP.parent / 'landing-page' / 'public']
ENVIADOS = Path(tempfile.mkdtemp(prefix='vibester-api-local-'))

# Quando cada evento acontece: (dias a partir de hoje, hora, duração em horas).
# Hora zero ou negativa = já começou: 0 na hora cheia mais recente, -2 duas
# horas antes dela. São quatro assim porque o carrossel "Tá rolando" só anda
# sozinho com dois ou mais.
AGENDA = [
    (0, -3, 8), (0, 21.5, 6), (0, -1, 6), (0, 0, 5), (0, -2, 7), (1, 20, 4),
    (1, 22, 5), (2, 17, 6), (3, 21, 5), (3, 23, 5), (4, 18, 5), (5, 22, 5),
    (6, 19, 4), (8, 21, 5),
]

PERFIS_DE_EXEMPLO = {
    'exemplo-rafa': ('Rafa Costa', 'rafa.costa', 'sempre no próximo rolê.', 412, 230),
    'exemplo-bia': ('Bia Santos', 'biasantos', 'música boa e gente boa.', 1280, 341),
    'exemplo-duda': ('Duda Alves', 'duda.alves', '', 96, 118),
}

# Vibe e favoritos semeados em quem ainda não gravou os seus, sempre os mesmos
# para a mesma conta.
# Os ids são os de lib/utils/vibe.dart.
VIBES = [
    'balada', 'eletronico', 'rock', 'sertanejo', 'festival', 'boteco', 'gastronomia',
    'churrasco', 'cafe', 'aconchego', 'games', 'sobremesa', 'cinema', 'leitura',
    'treino', 'trilha', 'viagem', 'rua',
]
VIBES_DE_EXEMPLO = {'exemplo-rafa': 'balada', 'exemplo-bia': 'rock', 'exemplo-duda': 'games'}

# (id, autor, nome do lugar, foto, texto, minutos atrás, curtidas)
# Quatro são do mesmo lugar, para a fileira "Mais 2 pessoas por lá" aparecer.
POSTS_DE_EXEMPLO = [
    ('exemplo-1', 'exemplo-rafa', 'Ultra Club', 'baladas.jpg',
     'pista cheia e o som tá absurdo. quem ainda tá em casa, vem.', 6, 148),
    ('exemplo-2', 'exemplo-bia', 'Boteco Do Neco', 'vibe-story-2.png',
     'happy hour que virou noite', 24, 63),
    ('exemplo-5', 'exemplo-bia', 'Ultra Club', 'vibe-story-5.png', 'esse drop', 31, 92),
    ('exemplo-6', 'exemplo-duda', 'Ultra Club', 'eventos.jpg', '', 48, 17),
    ('exemplo-7', 'exemplo-bia', 'Ultra Club', 'vibe-story-1.png', 'ainda cedo', 66, 40),
    ('exemplo-3', 'exemplo-duda', 'New York Lounge - NYL', 'lounges.jpg',
     'primeira vez aqui. já quero voltar.', 75, 21),
    ('exemplo-8', 'exemplo-bia', 'Folks Pub Sertanejo - Maringá', 'vibe-story-3.png',
     'fui pela banda, fiquei pela galera', 130, 58),
    ('exemplo-4', 'exemplo-rafa', 'The Irish House Pub Bar e Restaurante', 'restaurantes.jpg',
     'janta antes do rolê é lei', 190, 34),
    ('exemplo-9', 'exemplo-duda', 'Gin Bar Maringá', 'vibe-story-4.png',
     'pedi um drink e veio um show', 260, 71),
    ('exemplo-10', 'exemplo-rafa', "Filin'", 'bares.jpg', 'saideira. juro.', 400, 29),
]

# Fora do feed; só na página do lugar e na sugestão "Fotos de quem postou de lá".
POSTS_SO_DO_LUGAR = [
    ('exemplo-11', 'exemplo-bia', 'Hands Bar Board Games', 'vibe-story-6.png', 'mesa grande, noite boa', 4000, 18),
    ('exemplo-12', 'exemplo-duda', 'Hands Bar Board Games', 'bares.jpg', '', 5600, 9),
    ('exemplo-13', 'exemplo-rafa', 'Hands Bar Board Games', 'vibe-story-2.png', '', 9000, 26),
]

trava = threading.RLock()
cache = {}
contas = {}
perfis_editados = {}
seguindo = {}
bloqueados = {}
presencas = {}
posts = []
curtidas = set()
notificacoes_lidas = set()
tipos_enviados = {}


def agora():
    return datetime.now().astimezone()


def iso(quando):
    return quando.astimezone(timezone.utc).strftime('%Y-%m-%dT%H:%M:%S.000Z')


def de_producao(caminho):
    """GET público em produção, com cache de um minuto e reserva offline."""
    guardado = cache.get(caminho)
    if guardado and time.time() - guardado[0] < 60:
        return guardado[1]
    pedido = urllib.request.Request(PRODUCAO + caminho, headers={'User-Agent': 'api-local'})
    try:
        with urllib.request.urlopen(pedido, timeout=8) as resposta:
            dados = json.loads(resposta.read())
    except (urllib.error.URLError, ValueError, OSError):
        return guardado[1] if guardado else None
    cache[caminho] = (time.time(), dados)
    return dados


# ------------------------------------------------------------------- eventos


def datas_da_semana():
    """id do evento -> (início, fim). Fotos únicas primeiro, para variar."""
    eventos = de_producao('/event/events') or []
    fotos = Counter(e.get('photoUrl') for e in eventos)
    ordem = sorted(eventos, key=lambda e: (fotos[e.get('photoUrl')], e['name']))
    hoje = agora().replace(hour=0, minute=0, second=0, microsecond=0)
    datas = {}
    for i, evento in enumerate(ordem):
        dias, hora, duracao = AGENDA[i % len(AGENDA)]
        if hora <= 0:
            hora_cheia = agora().replace(minute=0, second=0, microsecond=0)
            inicio = hora_cheia + timedelta(hours=hora)
        else:
            inicio = hoje + timedelta(days=dias, hours=hora)
        datas[evento['id']] = (inicio, inicio + timedelta(hours=duracao))
    return datas


def na_semana(evento):
    datas = datas_da_semana().get(evento.get('id'))
    if not datas:
        return evento
    locais = sum(
        (1 if vai else -1)
        for quem in presencas.values()
        for alvo, vai in quem.items()
        if alvo == evento['id']
    )
    return {
        **evento,
        'startDate': iso(datas[0]),
        'endDate': iso(datas[1]),
        'totalConfirmed': max(0, (evento.get('totalConfirmed') or 0) + locais),
    }


def por_data(eventos):
    return sorted((na_semana(e) for e in eventos or []), key=lambda e: e['startDate'])


def confirmados(conta):
    base = {e['id'] for e in de_producao(f'/event/events/checkins/{conta}') or []}
    for evento, vai in presencas.get(conta, {}).items():
        (base.add if vai else base.discard)(evento)
    return base


# -------------------------------------------------------------------- perfis


def perfil(conta):
    if conta in PERFIS_DE_EXEMPLO:
        nome, usuario, bio, seguidores, segue = PERFIS_DE_EXEMPLO[conta]
        dados = {'accountId': conta, 'name': nome, 'username': usuario, 'bio': bio,
                 'avatarUrl': None, 'followers': seguidores, 'following': segue}
    else:
        dados = de_producao(f'/user/users/profile/{conta}') or contas.get(conta) or {
            'accountId': conta, 'name': 'Conta de teste', 'username': 'teste', 'bio': '',
            'avatarUrl': None, 'followers': 0, 'following': 0}
    dados = {'vibe': None, 'favoritePlaceIds': [], 'favoritesHidden': False, **dados, 'profileId': conta, **perfis_editados.get(conta, {})}
    dados['totalPosts'] = len([p for p in posts if p['userId'] == conta])
    dados['followers'] = (dados.get('followers') or 0) + sum(
        1 if alvos[conta] else -1 for alvos in seguindo.values() if conta in alvos)
    dados['following'] = (dados.get('following') or 0) + sum(
        1 if vai else -1 for vai in seguindo.get(conta, {}).values())
    return dados


FAVORITOS_DE_EXEMPLO = {
    'exemplo-rafa': ['Folks', 'Ultra', "Filin'", 'New York'],
    'exemplo-bia': ['Gin Bar', 'Irish', 'MPB', 'Democratic'],
    'exemplo-duda': ['Budega', 'Turco', 'Hands', 'Atari'],
}


def favoritos_semeados(conta):
    lugares = (de_producao('/establishment/establishments?limit=100') or {}).get('data') or []
    if conta in FAVORITOS_DE_EXEMPLO:
        return [l['id'] for nome in FAVORITOS_DE_EXEMPLO[conta]
                for l in lugares if l['name'].startswith(nome) or f' {nome} ' in l['name']]
    sorte = sum(conta.encode())
    return [lugares[(sorte + i * 5) % len(lugares)]['id'] for i in range(3 + sorte % 4)] if lugares else []


def vibe_semeada(conta):
    return VIBES_DE_EXEMPLO.get(conta) or VIBES[sum(conta.encode()) % len(VIBES)]


def entrar(corpo):
    """Qualquer senha serve. O usuário digitado define qual perfil aparece."""
    digitado = (corpo.get('username') or corpo.get('email') or 'teste').strip()
    usuario = digitado.split('@')[0] if '@' in digitado[1:] else digitado.lstrip('@')
    achados = de_producao('/user/users/search?limit=20&page=1&q=' + urllib.parse.quote(usuario))
    conta = next(
        (p['accountId'] for p in (achados or {}).get('data', [])
         if (p.get('username') or '').lstrip('@').lower() == usuario.lower()),
        None)
    if conta is None:
        conta = 'local-' + re.sub(r'\W+', '-', usuario.lower())
        contas.setdefault(conta, {
            'accountId': conta, 'name': usuario, 'username': usuario, 'bio': '',
            'avatarUrl': None, 'followers': 0, 'following': 0})
    return {**par_de_tokens(conta), 'accountId': conta, 'authId': conta}


def par_de_tokens(conta):
    def parte(dados):
        return base64.urlsafe_b64encode(json.dumps(dados).encode()).decode().rstrip('=')

    validade = int(time.time()) + 30 * 24 * 3600
    token = f"{parte({'alg': 'none'})}.{parte({'sub': conta, 'exp': validade})}.local"
    return {'accessToken': token, 'refreshToken': f'local:{conta}'}


# --------------------------------------------------------------------- posts


def posts_de_exemplo(host, exemplos):
    lugares = (de_producao('/establishment/establishments') or {}).get('data') or []
    lugares = {l['name']: l for l in lugares}
    for id_, autor, lugar, foto, texto, minutos, likes in exemplos:
        onde = lugares.get(lugar, {})
        url = f'http://{host}/imagens/{foto}'
        yield {
            'postId': id_, 'userId': autor, 'caption': texto,
            'userUsername': PERFIS_DE_EXEMPLO[autor][1], 'userProfilePicture': None,
            'media': [{'url': url, 'type': 'IMAGE'}], 'imageUrls': [url],
            'establishmentId': onde.get('id'), 'establishmentName': onde.get('name'),
            'totalLikes': likes, 'totalComments': 0, 'isDeleted': False,
            'createdAt': iso(agora() - timedelta(minutes=minutos)), 'updatedAt': iso(agora()),
        }


def todos_os_posts(host, exemplos=POSTS_DE_EXEMPLO + POSTS_SO_DO_LUGAR):
    return [
        {**p, 'isLiked': p['postId'] in curtidas,
         'totalLikes': p['totalLikes'] + (p['postId'] in curtidas)}
        for p in [*reversed(posts), *posts_de_exemplo(host, exemplos)]
    ]


def como_item_de_feed(post, conta):
    return {
        'item_id': post['postId'], 'item_type': 'USER_POST', 'user_id': conta,
        'author_id': post['userId'], 'author_username': post['userUsername'],
        'author_profile_picture': post['userProfilePicture'],
        'establishment_id': post['establishmentId'],
        'establishment_name': post['establishmentName'],
        'content': post['caption'], 'media': post['media'], 'image_urls': post['imageUrls'],
        'total_likes': post['totalLikes'], 'total_comments': 0, 'is_liked': post['isLiked'],
        'created_at': post['createdAt'], 'updated_at': post['updatedAt'],
    }


def publicar(corpo):
    midias = corpo.get('media') or []
    post = {
        'postId': str(uuid.uuid4()), 'userId': corpo.get('userId'),
        'userUsername': corpo.get('userUsername') or '',
        'userProfilePicture': corpo.get('userProfilePicture'),
        'caption': corpo.get('caption') or '', 'media': midias,
        'imageUrls': [m['url'] for m in midias if m.get('type') == 'IMAGE'],
        'establishmentId': corpo.get('establishmentId'),
        'establishmentName': corpo.get('establishmentName'),
        'totalLikes': 0, 'totalComments': 0, 'isDeleted': False,
        'createdAt': iso(agora()), 'updatedAt': iso(agora()),
    }
    posts.append(post)
    return post


def notificacoes(conta, host):
    def item(id_, tipo, autor, texto, minutos, outros=0, foto=None, lida=False):
        nome, usuario = PERFIS_DE_EXEMPLO[autor][:2]
        dados = {
            'id': id_, 'type': tipo, 'refId': 'exemplo-1', 'othersCount': outros,
            'totalCount': outros + 1, 'content': texto,
            'read': lida or conta in notificacoes_lidas,
            'createdAt': iso(agora() - timedelta(minutes=minutos)),
            'actor': {'name': nome, 'username': usuario, 'avatarUrl': None},
        }
        if foto:
            dados['post'] = {'imageUrl': f'http://{host}/imagens/{foto}',
                             'caption': '', 'isDeleted': False}
        return dados

    return [
        item('n1', 'like', 'exemplo-rafa', 'curtiu seu post', 4, outros=12, foto='bares.jpg'),
        item('n2', 'follow', 'exemplo-bia', 'começou a seguir você', 18),
        item('n3', 'like', 'exemplo-duda', 'curtiu seu post', 52, foto='lounges.jpg', lida=True),
        item('n4', 'follow', 'exemplo-duda', 'começou a seguir você', 60 * 26, lida=True),
    ]


# -------------------------------------------------------------------- rotas


class Resposta(Exception):
    def __init__(self, status, corpo):
        super().__init__(status)
        self.status, self.corpo = status, corpo


def rota(metodo, url, corpo, conta, host):
    partes = [urllib.parse.unquote(p) for p in url.path.split('/') if p]
    servico, resto = (partes[0], partes[1:]) if partes else ('', [])

    if servico == 'auth':
        acao = '/'.join(resto)
        if acao == 'login':
            return entrar(corpo)
        if acao == 'refresh':
            return par_de_tokens((corpo.get('refreshToken') or 'local:teste')[6:])
        if metodo == 'DELETE':
            raise Resposta(403, {'error': 'A API local não exclui conta'})
        return {'message': 'ok'}

    if servico == 'user' and resto[:1] == ['users']:
        r = resto[1:]
        if r[:1] == ['profile']:
            if metodo == 'GET':
                dados = perfil(r[1])
                # Os próprios não são semeados: quem testa quer ver os que marcou.
                if r[1] != conta:
                    dados['vibe'] = dados['vibe'] or vibe_semeada(r[1])
                    dados['favoritePlaceIds'] = dados['favoritePlaceIds'] or favoritos_semeados(r[1])
                    if dados.pop('favoritesHidden'):
                        del dados['favoritePlaceIds']
                return dados
            if r[1] == 'taste':
                perfis_editados.setdefault(conta, {}).update(corpo)
                return perfil(conta)
            if r[1] == 'followers':
                alvo, quem = corpo['followingId'], corpo['followerId']
                base = de_producao(f'/user/users/{quem}/follows/{alvo}') or {}
                quer = r[2] == 'increase'
                escolhas = seguindo.setdefault(quem, {})
                if quer == bool(base.get('isFollowing')):
                    escolhas.pop(alvo, None)
                else:
                    escolhas[alvo] = quer
                return {'message': 'ok'}
            mudanca = {c: corpo[c] for c in ('name', 'username', 'bio', 'avatarUrl') if c in corpo}
            perfis_editados.setdefault(corpo['accountId'], {}).update(mudanca)
            return perfil(corpo['accountId'])
        if r[:1] == ['blocks']:
            meus = bloqueados.setdefault(conta, {})
            if metodo == 'POST':
                meus[corpo['blockedId']] = iso(agora())
            elif metodo == 'DELETE':
                meus.pop(r[1], None)
            elif len(r) == 3:
                return {'blocking': r[1] in meus, 'blockedBy': False}
            return {'data': [{**perfil(c), 'blockedAt': q} for c, q in meus.items()],
                    'nextCursor': None}
        if len(r) == 3 and r[1] == 'follows':
            escolha = seguindo.get(r[0], {}).get(r[2])
            if escolha is not None:
                return {'isFollowing': escolha}
            return de_producao(url.path) or {'isFollowing': False}
        if r[:1] == ['reports']:
            raise Resposta(201, {'message': 'ok'})
        if metodo == 'GET' and r[-1:] in (['followers'], ['following'], ['search']):
            vazio = {'data': [], 'nextCursor': None}
            return de_producao(f'{url.path}?{url.query}') or vazio

    if servico == 'event':
        r = resto[1:]
        if r[1:2] == ['checkin']:
            if metodo == 'GET':
                return {'checkedIn': r[0] in confirmados(r[2])}
            quem, quer = corpo['userId'], metodo == 'POST'
            base = {e['id'] for e in de_producao(f'/event/events/checkins/{quem}') or []}
            escolhas = presencas.setdefault(quem, {})
            if quer == (r[0] in base):
                escolhas.pop(r[0], None)
            else:
                escolhas[r[0]] = quer
            return {'checkedIn': quer}
        if r[:1] == ['checkins']:
            ids = confirmados(r[1])
            return [e for e in por_data(de_producao('/event/events')) if e['id'] in ids]
        if r[:1] == ['week']:
            limite = iso(agora() + timedelta(days=7))
            return [e for e in por_data(de_producao('/event/events')) if e['startDate'] < limite]
        dados = de_producao(url.path + (f'?{url.query}' if url.query else ''))
        if isinstance(dados, list):
            return por_data(dados)
        if dados:
            return na_semana(dados)

    if servico == 'establishment':
        if metodo != 'GET':
            return {'message': 'ok'}
        dados = de_producao(url.path + (f'?{url.query}' if url.query else ''))
        if dados is not None:
            return dados

    if servico == 'feed':
        return {'items': [como_item_de_feed(p, conta) for p in todos_os_posts(host, POSTS_DE_EXEMPLO)],
                'nextCursor': None}

    if servico == 'post':
        if resto == ['posts', 'upload-url']:
            urls = []
            for arquivo in corpo['files']:
                chave = uuid.uuid4().hex
                tipos_enviados[chave] = arquivo['contentType']
                endereco = f'http://{host}/enviados/{chave}'
                urls.append({'uploadUrl': endereco, 'publicUrl': endereco, 'key': chave,
                             'contentType': arquivo['contentType']})
            return urls
        if resto == ['posts']:
            raise Resposta(201, publicar(corpo))
        if resto[2:] == ['likes']:
            (curtidas.add if metodo == 'POST' else curtidas.discard)(resto[1])
            return {'message': 'ok'}
        if resto[2:] == ['posts']:
            campo = 'userId' if resto[0] == 'users' else 'establishmentId'
            return [p for p in todos_os_posts(host) if p[campo] == resto[1]]
        if metodo == 'DELETE':
            posts[:] = [p for p in posts if p['postId'] != resto[1]]
            return {'message': 'ok'}
        for post in todos_os_posts(host):
            if post['postId'] == resto[1]:
                return post

    if servico == 'notification':
        if resto[2:] == ['read']:
            notificacoes_lidas.add(resto[1])
            return {'message': 'ok'}
        itens = notificacoes(resto[1], host)
        if resto[2:] == ['unread-count']:
            return {'count': len([n for n in itens if not n['read']])}
        return {'items': itens}

    if servico == 'interaction':
        raise Resposta(202, {'message': 'ok'})

    raise Resposta(404, {'message': 'A API local não tem essa rota'})


class Atendente(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def atender(self):
        url = urllib.parse.urlparse(self.path)
        host = self.headers.get('Host') or f'localhost:{PORTA}'
        bruto = self.rfile.read(int(self.headers.get('Content-Length') or 0))

        if url.path.startswith('/imagens/'):
            nome = Path(url.path).name
            tipo = 'image/png' if nome.endswith('.png') else 'image/jpeg'
            pasta = next((p for p in IMAGENS if (p / nome).is_file()), IMAGENS[0])
            return self.arquivo(pasta / nome, tipo)
        if url.path.startswith('/enviados/'):
            chave = Path(url.path).name
            if chave not in tipos_enviados:
                return self.responder(404, {'message': 'Arquivo não encontrado'})
            if self.command == 'PUT':
                (ENVIADOS / chave).write_bytes(bruto)
                return self.responder(200, {})
            return self.arquivo(ENVIADOS / chave, tipos_enviados[chave])

        try:
            corpo = json.loads(bruto) if bruto else {}
        except ValueError:
            corpo = {}
        try:
            with trava:
                dados = rota(self.command, url, corpo, self.conta(), host)
            self.responder(200, dados)
        except Resposta as r:
            self.responder(r.status, r.corpo)
        except (KeyError, IndexError, TypeError) as erro:
            self.log_message('pedido fora do contrato: %r', erro)
            self.responder(400, {'message': 'Pedido fora do contrato'})

    do_GET = do_POST = do_PUT = do_PATCH = do_DELETE = atender

    def conta(self):
        try:
            miolo = self.headers['Authorization'].split('.')[1]
            return json.loads(base64.urlsafe_b64decode(miolo + '=' * (-len(miolo) % 4)))['sub']
        except Exception:
            return ''

    def responder(self, status, dados):
        self.enviar(status, json.dumps(dados, ensure_ascii=False).encode(),
                    {'Content-Type': 'application/json; charset=utf-8'})

    def arquivo(self, caminho, tipo):
        """Com suporte a Range: o player de vídeo do iOS só toca assim."""
        if not caminho.is_file():
            return self.responder(404, {'message': 'Arquivo não encontrado'})
        dados = caminho.read_bytes()
        cabecalho = {'Content-Type': tipo, 'Accept-Ranges': 'bytes'}
        faixa = re.match(r'bytes=(\d+)-(\d*)$', self.headers.get('Range') or '')
        if not faixa:
            return self.enviar(200, dados, cabecalho)
        inicio = int(faixa[1])
        fim = min(int(faixa[2] or len(dados) - 1), len(dados) - 1)
        cabecalho['Content-Range'] = f'bytes {inicio}-{fim}/{len(dados)}'
        self.enviar(206, dados[inicio:fim + 1], cabecalho)

    def enviar(self, status, corpo, cabecalho):
        self.send_response(status)
        for nome, valor in cabecalho.items():
            self.send_header(nome, valor)
        self.send_header('Content-Length', str(len(corpo)))
        self.end_headers()
        self.wfile.write(corpo)

    # Só método, caminho e status: corpo e cabeçalho carregam senha e token.
    def log_request(self, code='-', size='-'):
        self.log_message('%s %s %s', self.command, urllib.parse.urlparse(self.path).path, code)


if __name__ == '__main__':
    print(f'API local em http://localhost:{PORTA} (qualquer senha de 8 caracteres entra)', flush=True)
    ThreadingHTTPServer(('127.0.0.1', PORTA), Atendente).serve_forever()
