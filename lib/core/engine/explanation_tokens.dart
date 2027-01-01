/// Token types used by [ProgressiveExplanationText] to render Arabic prose
/// word-by-word (preserving ligatures) while isolating inline equations as
/// atomic LTR `WidgetSpan`s.
enum ExplanationTokenKind { word, mathEquation }

class ExplanationToken {
  const ExplanationToken({
    required this.kind,
    required this.text,
    this.trailingSpace = false,
  });

  final ExplanationTokenKind kind;
  final String text;
  final bool trailingSpace;

  @override
  String toString() =>
      'ExplanationToken($kind, "$text"${trailingSpace ? ', space' : ''})';
}

// Matches inline equations/comparisons (e.g. `2 × 86 = 172`, `222 − 172 = 50`,
// `−70 = −100 + 50 − 20`, `+4 = +5 − 1`, `22,274 ÷ 86`) OR standalone signed
// deltas (`+10`, `−100`, `−2`), ending strictly on a digit so trailing Arabic
// punctuation (`.`, `،`, `؛`, `؟`, `)`) is never swallowed or blocking a match.
final RegExp _equationTokenRegex = RegExp(
  r'(?<![A-Za-z0-9\u0621-\u064A\u066E-\u06D3])(?:'
  r'[+−\-]?\d(?:[\d,\.]*\d)?(?:\s*[÷×+−\-=<>≈≥≤]\s*[+−\-]?\d(?:[\d,\.]*\d)?)+'
  r'|'
  r'[+−\-]\d(?:[\d,\.]*\d)?'
  r')(?![A-Za-z0-9\u0621-\u064A\u066E-\u06D3])',
);

final RegExp _whitespaceRegex = RegExp(r'\s+');

/// Tokenizes [text] into whole words (NEVER character-by-character so Arabic
/// ligatures stay intact) and atomic inline [ExplanationTokenKind.mathEquation]
/// spans.
List<ExplanationToken> tokenizeExplanation(String text) {
  final cleaned = text.replaceAll('\u2066', '').replaceAll('\u2069', '').trim();
  if (cleaned.isEmpty) return const [];

  final tokens = <ExplanationToken>[];
  var cursor = 0;

  void addProseChunk(String chunk, {required bool hasFollowingEquation}) {
    if (chunk.isEmpty) return;
    final trimmedStart = chunk.trimLeft();
    if (trimmedStart.isEmpty) {
      if (tokens.isNotEmpty) {
        final prev = tokens.removeLast();
        tokens.add(
          ExplanationToken(
            kind: prev.kind,
            text: prev.text,
            trailingSpace: true,
          ),
        );
      }
      return;
    }
    final endedWithSpace = chunk.endsWith(' ') || chunk.endsWith('\t');
    final parts = trimmedStart
        .trimRight()
        .split(_whitespaceRegex)
        .where((p) => p.isNotEmpty)
        .toList();
    for (var i = 0; i < parts.length; i++) {
      final isLast = i == parts.length - 1;
      tokens.add(
        ExplanationToken(
          kind: ExplanationTokenKind.word,
          text: parts[i],
          trailingSpace: !isLast || (hasFollowingEquation && endedWithSpace),
        ),
      );
    }
  }

  for (final match in _equationTokenRegex.allMatches(cleaned)) {
    if (match.start > cursor) {
      addProseChunk(
        cleaned.substring(cursor, match.start),
        hasFollowingEquation: true,
      );
    }
    final eqText = match.group(0)!.trim();
    final hasSpaceAfter =
        match.end < cleaned.length && _whitespaceRegex.hasMatch(cleaned[match.end]);
    tokens.add(
      ExplanationToken(
        kind: ExplanationTokenKind.mathEquation,
        text: eqText,
        trailingSpace: hasSpaceAfter,
      ),
    );
    cursor = match.end;
  }

  if (cursor < cleaned.length) {
    addProseChunk(
      cleaned.substring(cursor),
      hasFollowingEquation: false,
    );
  }

  return List<ExplanationToken>.unmodifiable(tokens);
}
