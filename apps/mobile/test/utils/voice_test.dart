import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/utils/today_top.dart';

/// Trava da voz do app: reprova a volta das frases que o guia proíbe.
///
/// Lê o código de `lib/` e confere só o que está entre aspas. Comentário,
/// `debugPrint`, import, nome de classe e caminho de arquivo ficam de fora.
/// Mensagem de `Exception` conta como texto visível, porque as telas a mostram.
const _guide = 'apps/mobile/DESIGN_SYSTEM.md, seção 11 (Voz)';

/// Marca, no texto lido, o lugar de um `$valor`.
const _hole = '\uFFFC';

/// Frase proibida e o que usar no lugar.
const _forbidden = <String, String>{
  r'não\s+foi\s+possível': '"Não deu pra [ação]"',
  r'ocorreu\s+um\s+erro': '"[Coisa] não carregou"',
  r'com\s+sucesso': 'só o fato: "Senha trocada"',
  r'no\s+momento': '"agora" ou "por enquanto"',
  r'tente\s+novamente': '"Tenta de novo"',
  r'assim\s+que\s+existirem': 'só o fato: "Nenhuma foto ainda"',
  r'erro\s+ao': '"Não deu pra [ação]"',
  r'estabelecimentos?': '"lugar"',
  // O fim pode vir de fora: 'publicaç${n == 1 ? 'ão' : 'ões'}'.
  'publicaç(?:ão|ões|$_hole)': '"post"',
};

/// Textos que podem ficar, cada um com o motivo. Só entra aqui o que ninguém
/// lê na tela, ou o que o guia lista em "O que não pode mudar".
const _allowed = <({String file, String text, String reason})>[
  (
    file: 'lib/service/interaction/interaction_service.dart',
    text: 'Erro ao enviar interações',
    reason: 'telemetria: o tracker descarta o lote e a falha só vai para o log',
  ),
];

void main() {
  group('voz do app', () {
    late final List<_Text> texts;
    late final int fileCount;

    setUpAll(() {
      final files =
          Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      fileCount = files.length;
      texts = [
        for (final file in files)
          ..._readTexts(
            file.path.replaceAll(r'\', '/'),
            file.readAsStringSync(),
          ),
      ];
    });

    test('nenhum texto de lib/ usa frase proibida', () {
      // Sem isto, rodar da pasta errada passaria por não ler nada.
      expect(fileCount, greaterThan(100));
      expect(texts.length, greaterThan(1000));

      final found = _violations(texts);
      expect(
        found,
        isEmpty,
        reason:
            '\n${found.join('\n')}\n\n'
            'Guia: $_guide.\n'
            'Se ninguém lê esse texto na tela, acrescente-o a _allowed, em '
            'test/utils/voice_test.dart, com o motivo.',
      );
    });

    test('toda exceção ainda existe no código', () {
      for (final allowed in _allowed) {
        expect(
          texts.any((t) => t.file == allowed.file && t.value == allowed.text),
          isTrue,
          reason: 'Exceção sem uso, apague: ${allowed.file} "${allowed.text}"',
        );
      }
    });
  });

  group('a trava funciona', () {
    List<String> check(String source) =>
        _violations(_readTexts('lib/exemplo.dart', source));

    for (final phrase in [
      'Não foi possível abrir o mapa',
      'Ocorreu um erro',
      'Foto salva com sucesso',
      'Indisponível no momento.',
      'Tente novamente',
      'Aparecem aqui assim que existirem.',
      'Erro ao carregar',
      'Ver o estabelecimento',
      'Nenhum dos estabelecimentos',
      'Excluir publicação?',
      'AS PUBLICAÇÕES',
    ]) {
      test('pega "$phrase"', () {
        expect(check("final a = Text('$phrase');"), hasLength(1));
      });
    }

    test('diz arquivo, linha, frase, troca e guia', () {
      final found = check('''
void f() {
  // Erro ao ler este comentário não conta.
  show('Erro ao salvar');
}
''');
      expect(found.single, startsWith('lib/exemplo.dart:3 '));
      expect(found.single, contains('"Erro ao salvar"'));
      expect(found.single, contains('"Não deu pra [ação]"'));
    });

    test('junta a frase quebrada e aponta a linha em que ela começa', () {
      final found = check('''
final a = Text(
  'O mapa sumiu. Não foi '
  // Um comentário no meio não separa.
  'possível abrir.',
);
final b = 'Tudo certo, tente ' +
    'novamente.';
''');
      expect(found, hasLength(2));
      expect(found.first, startsWith('lib/exemplo.dart:2 '));
      expect(found.last, startsWith('lib/exemplo.dart:6 '));
    });

    test('entende aspas duplas, triplas, cruas e escapes', () {
      expect(check('final a = "Erro ao abrir";'), hasLength(1));
      expect(check('final a = r"Erro ao abrir";'), hasLength(1));
      expect(
        check("final a = '''Bora.\nNão foi\npossível''';").single,
        startsWith('lib/exemplo.dart:2 '),
      );
      expect(check(r"final a = 'No\u00A0momento não';"), hasLength(1));
      expect(check(r"final a = 'D\'água: erro ao abrir';"), hasLength(1));
    });

    test('entra na interpolação e segue depois dela', () {
      expect(
        check(
          r'''final a = 'Oi ${ok ? 'com sucesso' : "tá {"} e erro ao ir';''',
        ),
        hasLength(2),
      );
      expect(
        check(r"final a = '$n publicaç${n == 1 ? 'ão' : 'ões'}';"),
        hasLength(1),
      );
    });

    test('mensagem de Exception conta como texto visível', () {
      expect(check("throw Exception('Erro ao salvar');"), hasLength(1));
    });

    test('ignora comentário, log, import e nome de código', () {
      expect(
        check(r'''
import 'package:mobile/estabelecimento.dart';
/// Não foi possível: 'Erro ao abrir'.
/* Tente novamente /* com sucesso */ no momento */
class Publicacao { final String? estabelecimentoId; }
void f(Object e) {
  debugPrint('Não foi possível ler (${e.toString()}): $e');
  debugPrint(
    'Erro ao '
    'salvar',
  );
  open('assets/img/estabelecimento.jpg', json['estabelecimentoId']);
}
'''),
        isEmpty,
      );
    });

    test('o log não esconde o texto que vem depois dele', () {
      expect(
        check("void f() { debugPrint('a (b'); show('Erro ao salvar'); }"),
        hasLength(1),
      );
    });

    test('não confunde palavra parecida', () {
      expect(
        check('''
final a = ['Publicar', 'Publicado', 'Nos momentos bons', 'Com sucessos',
  'Erro aos poucos', 'Esse momento'];
'''),
        isEmpty,
      );
    });

    test('código que o leitor não entende reprova, em vez de passar', () {
      expect(() => check("final a = 'sem fim;"), throwsFormatException);
      expect(() => check('void f() {'), throwsFormatException);
    });

    test('a exceção vale só para o arquivo e o texto declarados', () {
      final allowed = _allowed.first;
      final source = "final a = '${allowed.text}';";
      expect(_violations(_readTexts(allowed.file, source)), isEmpty);
      expect(check(source), hasLength(1));
      expect(
        _violations(_readTexts(allowed.file, "final a = 'Erro ao abrir';")),
        hasLength(1),
      );
    });
  });

  test('toda fala do mascote tem até 18 caracteres', () {
    for (final mood in MascotMood.values) {
      final cast = mascotCast[mood] ?? const <MascotPose>[];
      expect(cast, isNotEmpty, reason: 'sem fala para ${mood.name}');
      for (final pose in cast) {
        expect(
          pose.speech.characters.length,
          inInclusiveRange(1, 18),
          reason: '${mood.name}: "${pose.speech}". Guia: $_guide.',
        );
      }
    }
  });
}

final _rules = [
  for (final MapEntry(:key, :value) in _forbidden.entries)
    (
      // `\b` não serve: para ele, letra com acento não é letra.
      pattern: RegExp(
        '(?<![\\p{L}\\d_])(?:$key)(?![\\p{L}\\d_])',
        caseSensitive: false,
        unicode: true,
      ),
      instead: value,
    ),
];

/// Caminho, rota ou chave: sem espaço, sem acento e com separador.
final _codeName = RegExp(r'^[\x21-\x7E]*[/_.][\x21-\x7E]*$');

List<String> _violations(List<_Text> texts) => [
  for (final text in texts)
    if (!_codeName.hasMatch(text.value) &&
        !_allowed.any((a) => a.file == text.file && a.text == text.value))
      for (final rule in _rules)
        for (final match in rule.pattern.allMatches(text.value))
          '${text.file}:${text.lines[match.start]} '
              '"${text.value.replaceAll(_hole, '…')}" '
              'usa "${match[0]!.replaceAll(_hole, '…')}". '
              'Prefira ${rule.instead}.',
];

/// Um texto do código, com as partes vizinhas já juntas.
class _Text {
  _Text(this.file);

  final String file;
  final _buffer = StringBuffer();

  /// A linha de cada caractere de [value].
  final lines = <int>[];

  String get value => _buffer.toString();

  void add(String chars, int line) {
    _buffer.write(chars);
    lines.addAll(List.filled(chars.length, line));
  }
}

List<_Text> _readTexts(String file, String source) =>
    _Reader(file, source).read();

/// Leitor mínimo de Dart: separa texto, comentário e código.
///
/// Uma expressão regular não basta, por causa da frase quebrada em linhas e da
/// interpolação com aspas dentro. Se ele se perder, lança [FormatException].
class _Reader {
  _Reader(this.file, this.source);

  final String file;
  final String source;
  final _texts = <_Text>[];
  int _at = 0;
  int _line = 1;

  static final _word = RegExp(r'[A-Za-z0-9_$]+');
  static final _name = RegExp(r'[A-Za-z_][A-Za-z0-9_]*');
  static const _directives = {'import', 'export', 'part'};
  static const _pairs = {'(': ')', '[': ']', '{': '}'};

  List<_Text> read() {
    _code(silent: false, nested: false);
    return _texts;
  }

  bool _next(String s) => source.startsWith(s, _at);

  Never _fail(String what) =>
      throw FormatException('$file:$_line: $what. Ajuste o leitor do teste.');

  /// Avança [count] caracteres, contando as linhas.
  void _skip(int count) {
    for (final end = _at + count; _at < end; _at++) {
      if (source[_at] == '\n') _line++;
    }
  }

  void _comment() {
    if (_next('//')) {
      final end = source.indexOf('\n', _at);
      _at = end < 0 ? source.length : end;
      return;
    }
    var depth = 0;
    do {
      if (_at >= source.length) _fail('comentário sem fim');
      if (_next('/*')) {
        depth++;
        _skip(2);
      } else if (_next('*/')) {
        depth--;
        _skip(2);
      } else {
        _skip(1);
      }
    } while (depth > 0);
  }

  /// Lê código até o fim do arquivo ou, se [nested], até a chave que fecha a
  /// interpolação. Em [silent], os textos são lidos e descartados.
  void _code({required bool silent, required bool nested}) {
    final open = <({String close, bool silent})>[];
    var directive = false;
    var word = '';
    _Text? text;

    while (_at < source.length) {
      final char = source[_at];

      if (char.trim().isEmpty) {
        _skip(1);
        continue;
      }
      if (_next('//') || _next('/*')) {
        _comment();
        continue;
      }

      final raw = _next("r'") || _next('r"');
      if (raw || char == "'" || char == '"') {
        final quiet = silent || directive || (open.lastOrNull?.silent ?? false);
        if (raw) _skip(1);
        if (text == null) {
          text = _Text(file);
          if (!quiet) _texts.add(text);
        }
        _string(text, raw: raw, silent: quiet);
        word = '';
        continue;
      }

      // 'a' + 'b' é a mesma frase.
      if (char == '+' && text != null) {
        _skip(1);
        continue;
      }
      text = null;

      final match = _word.matchAsPrefix(source, _at);
      if (match != null) {
        word = match[0]!;
        if (open.isEmpty && !nested && _directives.contains(word)) {
          directive = true;
        }
        _skip(word.length);
        continue;
      }

      if (_pairs[char] case final close?) {
        final outer = open.lastOrNull?.silent ?? false;
        open.add((
          close: close,
          silent: outer || (char == '(' && word == 'debugPrint'),
        ));
      } else if (_pairs.containsValue(char)) {
        if (open.isEmpty && nested && char == '}') return;
        if (open.isEmpty || open.removeLast().close != char) {
          _fail('"$char" sem par');
        }
      } else if (char == ';') {
        directive = false;
      }
      word = '';
      _skip(1);
    }

    if (nested || open.isNotEmpty) _fail('o arquivo acabou no meio do código');
  }

  void _string(_Text text, {required bool raw, required bool silent}) {
    final quote = _next(source[_at] * 3) ? source[_at] * 3 : source[_at];
    _skip(quote.length);

    while (!_next(quote)) {
      if (_at >= source.length || (quote.length == 1 && _next('\n'))) {
        _fail('texto sem fim');
      }
      if (!raw && _next(r'\')) {
        _escape(text);
      } else if (!raw && _next(r'$')) {
        text.add(_hole, _line);
        _skip(1);
        if (_next('{')) {
          _skip(1);
          _code(silent: silent, nested: true);
          _skip(1);
        } else {
          _skip(_name.matchAsPrefix(source, _at)?[0]!.length ?? 0);
        }
      } else {
        text.add(source[_at], _line);
        _skip(1);
      }
    }
    _skip(quote.length);
  }

  static final _codePoint = RegExp(
    r'\\(?:u\{([0-9a-fA-F]+)\}|u([0-9a-fA-F]{4})|x([0-9a-fA-F]{2}))',
  );

  void _escape(_Text text) {
    final code = _codePoint.matchAsPrefix(source, _at);
    if (code != null) {
      final hex = code[1] ?? code[2] ?? code[3]!;
      text.add(String.fromCharCode(int.parse(hex, radix: 16)), _line);
      _skip(code[0]!.length);
      return;
    }
    final char = source[_at + 1];
    text.add('nrtbfv'.contains(char) ? ' ' : char, _line);
    _skip(2);
  }
}
