import 'dart:math';

enum FieldType { select, number }

/// 1つの解答欄の仕様
class FieldSpec {
  final String key;
  final FieldType type;
  final String label;
  final List<String>? options; // select 用

  FieldSpec({
    required this.key,
    required this.type,
    required this.label,
    this.options,
  });
}

/// 1問分のデータ
class Question {
  final String equationText;
  final String instruction;
  final List<FieldSpec> fields;
  final bool Function(Map<String, String> answers) checkCorrect;
  final bool Function(Map<String, String> answers) isFilled;
  final String explanation;

  Question({
    required this.equationText,
    required this.instruction,
    required this.fields,
    required this.checkCorrect,
    required this.isFilled,
    required this.explanation,
  });
}

int? parseIntField(String? s) {
  if (s == null) return null;
  final t = s.trim();
  if (t.isEmpty) return null;
  return int.tryParse(t);
}

// ------------------- 表示用フォーマッタ -------------------

/// ax^2 + bx + c 形式の文字列を作る（a=0は不可）
String formatQuadratic(int a, int b, int c) {
  final parts = <MapEntry<bool, String>>[];
  if (a != 0) {
    final abs = a.abs();
    final text = (abs == 1 ? '' : '$abs') + 'x²';
    parts.add(MapEntry(a < 0, text));
  }
  if (b != 0) {
    final abs = b.abs();
    final text = (abs == 1 ? '' : '$abs') + 'x';
    parts.add(MapEntry(b < 0, text));
  }
  if (c != 0 || parts.isEmpty) {
    parts.add(MapEntry(c < 0, '${c.abs()}'));
  }
  return _joinTerms(parts);
}

/// mx + n 形式の文字列を作る
String formatLinear(int m, int n) => formatLinearVar(m, n, 'x');

String formatLinearVar(int m, int n, String varName) {
  final parts = <MapEntry<bool, String>>[];
  if (m != 0) {
    final abs = m.abs();
    final text = (abs == 1 ? '' : '$abs') + varName;
    parts.add(MapEntry(m < 0, text));
  }
  if (n != 0 || parts.isEmpty) {
    parts.add(MapEntry(n < 0, '${n.abs()}'));
  }
  return _joinTerms(parts);
}

/// x² + bx + k + c = 0 の形式（kを含む2次方程式）
String quadWithK(int b, int c) {
  final base = formatQuadratic(1, b, 0);
  String tail;
  if (c > 0) {
    tail = ' + k + $c';
  } else if (c < 0) {
    tail = ' + k - ${c.abs()}';
  } else {
    tail = ' + k';
  }
  return '$base$tail = 0';
}

/// y = mx + k の形式（kを含む直線）
String lineWithK(int m) {
  if (m == 0) return 'y = k';
  final base = formatLinearVar(m, 0, 'x');
  return 'y = $base + k';
}

String _joinTerms(List<MapEntry<bool, String>> parts) {
  final sb = StringBuffer();
  for (var i = 0; i < parts.length; i++) {
    final neg = parts[i].key;
    final text = parts[i].value;
    if (i == 0) {
      sb.write(neg ? '-$text' : text);
    } else {
      sb.write(neg ? ' - $text' : ' + $text');
    }
  }
  return sb.toString();
}

// ------------------- 乱数ユーティリティ -------------------

int randRange(Random rnd, int minInclusive, int maxInclusive) {
  return minInclusive + rnd.nextInt(maxInclusive - minInclusive + 1);
}

int randNonZero(Random rnd, int minInclusive, int maxInclusive) {
  int v;
  do {
    v = randRange(rnd, minInclusive, maxInclusive);
  } while (v == 0);
  return v;
}

// ------------------- 「kの範囲」問題の共通ビルダー -------------------
// 判別式Dがkの1次式になっている場合の「異なる2つの実数解/重解/実数解なし/実数解あり」
// といったパターンを共通処理する。

enum RangeCondition { gt, eq, lt, ge }

class RangePhrase {
  final String gt;
  final String eq;
  final String lt;
  final String ge;
  const RangePhrase({
    required this.gt,
    required this.eq,
    required this.lt,
    required this.ge,
  });
}

Question buildRangeQuestion({
  required Random rnd,
  required String equationText,
  required RangePhrase phrase,
  required bool decreasing, // true: D>0 のとき k<bound になる
  required int bound,
  required String Function(RangeCondition cond, String correctSign)
      explanationBuilder,
}) {
  final cond = RangeCondition.values[rnd.nextInt(RangeCondition.values.length)];
  String condText;
  switch (cond) {
    case RangeCondition.gt:
      condText = phrase.gt;
      break;
    case RangeCondition.eq:
      condText = phrase.eq;
      break;
    case RangeCondition.lt:
      condText = phrase.lt;
      break;
    case RangeCondition.ge:
      condText = phrase.ge;
      break;
  }

  // 「=」も含めて記号の選択肢を統一し、常に
  // 「k [記号] [値]」の1行で答える形式にする(UIを一貫させ分かりやすくする)。
  String correctSign;
  String instructionSuffix;
  if (cond == RangeCondition.eq) {
    correctSign = '=';
    instructionSuffix = 'kの値を求めよ。';
  } else if (cond == RangeCondition.gt) {
    correctSign = decreasing ? '<' : '>';
    instructionSuffix = 'kの値の範囲を求めよ。';
  } else if (cond == RangeCondition.lt) {
    correctSign = decreasing ? '>' : '<';
    instructionSuffix = 'kの値の範囲を求めよ。';
  } else {
    correctSign = decreasing ? '≦' : '≧';
    instructionSuffix = 'kの値の範囲を求めよ。';
  }

  final fields = [
    FieldSpec(
      key: 'sign',
      type: FieldType.select,
      label: '記号',
      options: const ['<', '>', '≦', '≧', '='],
    ),
    FieldSpec(key: 'bound', type: FieldType.number, label: '値'),
  ];
  return Question(
    equationText: equationText,
    instruction: '$condText ような定数 $instructionSuffix\n'
        '（下の「k」に続けて記号と値を選んで答えよう）',
    fields: fields,
    isFilled: (a) => (a['sign'] ?? '').isNotEmpty && (a['bound'] ?? '').isNotEmpty,
    checkCorrect: (a) =>
        a['sign'] == correctSign && parseIntField(a['bound']) == bound,
    explanation: explanationBuilder(cond, correctSign),
  );
}
