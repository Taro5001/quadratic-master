import 'dart:math';
import 'package:flutter/material.dart';
import '../models/quiz_models.dart';
import '../models/unit.dart';

// =====================================================================
// 共通: 判別式の符号から「実数解・共有点の個数」を作る系のロジック
// =====================================================================

/// D>0 / D=0 / D<0 のいずれかになるよう a,b,c を作る（a*x^2+b*x+c=0 用）
/// target: 0 => D>0 (2個), 1 => D=0 (1個/重解), 2 => D<0 (0個)
class ABC {
  final int a, b, c, d;
  ABC(this.a, this.b, this.c, this.d);
}

ABC _makeDiscriminantCase(Random rnd, int target, List<int> aChoices) {
  if (target == 1) {
    // D = 0 を直接構成: a*x^2 + 2ap*x + a*p^2 = 0
    final a = aChoices[rnd.nextInt(aChoices.length)];
    final p = randRange(rnd, -6, 6);
    final b = 2 * a * p;
    final c = a * p * p;
    return ABC(a, b, c, 0);
  }
  // rejection sampling for D>0 / D<0
  for (var i = 0; i < 500; i++) {
    final a = aChoices[rnd.nextInt(aChoices.length)];
    final b = randRange(rnd, -9, 9);
    final c = randRange(rnd, -9, 9);
    final d = b * b - 4 * a * c;
    if (target == 0 && d > 0) return ABC(a, b, c, d);
    if (target == 2 && d < 0) return ABC(a, b, c, d);
  }
  // フォールバック(理論上ほぼ到達しない)
  if (target == 0) {
    return ABC(1, 9, -9, 9 * 9 + 36);
  } else {
    return ABC(1, 1, 9, 1 - 36);
  }
}

String _discriminantExplain({
  required int a,
  required int b,
  required int c,
  required int d,
  required String subject, // "2次方程式" or "2次関数のグラフとx軸"
}) {
  final sb = StringBuffer();
  sb.writeln('判別式 D = b² − 4ac を計算する。');
  final bTerm = b < 0 ? '(${b})²' : '$b²';
  final acTerm = '4×$a×($c)';
  sb.writeln('D = $bTerm − $acTerm = ${b * b} − ${4 * a * c} = $d');
  if (d > 0) {
    sb.writeln('D > 0 なので、$subjectの共有点(実数解)は 2個。');
  } else if (d == 0) {
    sb.writeln('D = 0 なので、$subjectの共有点(実数解)は 1個(重解)。');
  } else {
    sb.writeln('D < 0 なので、$subjectの共有点(実数解)は 0個。');
  }
  return sb.toString();
}

// =====================================================================
// 単元1: 2次方程式の実数解の個数
// =====================================================================

Question _unit1Basic(Random rnd) {
  final target = rnd.nextInt(3);
  final abc = _makeDiscriminantCase(rnd, target, [1, 2, 3, 4, 5]);
  final eq = '${formatQuadratic(abc.a, abc.b, abc.c)} = 0';
  final d = abc.b * abc.b - 4 * abc.a * abc.c;
  String correct;
  if (d > 0) {
    correct = '2個';
  } else if (d == 0) {
    correct = '1個';
  } else {
    correct = '0個';
  }
  return Question(
    equationText: eq,
    instruction: 'この2次方程式の実数解の個数を求めよ。',
    fields: [
      FieldSpec(
        key: 'count',
        type: FieldType.select,
        label: '実数解の個数',
        options: const ['2個', '1個', '0個'],
      ),
    ],
    isFilled: (a) => (a['count'] ?? '').isNotEmpty,
    checkCorrect: (a) => a['count'] == correct,
    explanation: _discriminantExplain(
      a: abc.a,
      b: abc.b,
      c: abc.c,
      d: d,
      subject: 'この2次方程式',
    ),
  );
}

Question _unit1Advanced(Random rnd) {
  final b = randNonZero(rnd, -5, 5) * 2; // 偶数にして割り切れるようにする
  final c = randRange(rnd, -9, 9);
  final m = b * b - 4 * c; // D = -4k + m
  final bound = m ~/ 4;
  final eq = quadWithK(b, c);
  return buildRangeQuestion(
    rnd: rnd,
    equationText: eq,
    phrase: const RangePhrase(
      gt: '異なる2つの実数解をもつ',
      eq: '重解(1つの実数解)をもつ',
      lt: '実数解をもたない',
      ge: '実数解をもつ',
    ),
    decreasing: true,
    bound: bound,
    explanationBuilder: (cond, sign) {
      final sb = StringBuffer();
      sb.writeln('判別式 D = b² − 4ac を計算する。(a=1)');
      final bTerm = b < 0 ? '(${b})²' : '$b²';
      sb.writeln('D = $bTerm − 4×1×(k + $c) = ${b * b} − 4k − ${4 * c}');
      sb.writeln('D = −4k + $m');
      if (cond == RangeCondition.eq) {
        sb.writeln('重解をもつのは D = 0 のときなので、');
        sb.writeln('−4k + $m = 0 より k = $bound');
      } else {
        sb.writeln('条件を D の不等式に直し、k について解くと');
        sb.writeln('k $sign $bound');
      }
      return sb.toString();
    },
  );
}

// =====================================================================
// 単元2: 2次関数のグラフとx軸の共有点のx座標
// =====================================================================

Question _unit2Question(Random rnd, {required bool advanced}) {
  final a = advanced ? (rnd.nextBool() ? 1 : -1) : 1;
  final range = advanced ? 10 : 7;
  int r1 = randRange(rnd, -range, range);
  int r2 = randRange(rnd, -range, range);
  // 6割くらいは異なる解、4割は重解(接する)にする
  final wantDouble = rnd.nextInt(10) < 3;
  if (wantDouble) {
    r2 = r1;
  } else if (r1 == r2) {
    r2 = r1 + (rnd.nextBool() ? 1 : -1);
  }
  final b = -a * (r1 + r2);
  final c = a * r1 * r2;
  final eq = 'y = ${formatQuadratic(a, b, c)}';
  final small = min(r1, r2);
  final large = max(r1, r2);

  final sb = StringBuffer();
  sb.writeln('x軸との共有点のx座標は、y=0とおいた2次方程式');
  sb.writeln('${formatQuadratic(a, b, c)} = 0 の実数解である。');
  if (a == 1) {
    sb.writeln('左辺を因数分解すると (x − ($r1))(x − ($r2)) = 0');
  } else {
    sb.writeln('左辺を因数分解すると ${a < 0 ? '-' : ''}(x − ($r1))(x − ($r2)) = 0');
  }
  if (small == large) {
    sb.writeln('よって x = $small (重解、接している)');
  } else {
    sb.writeln('よって x = $small, $large');
  }

  return Question(
    equationText: eq,
    instruction: small == large
        ? 'x軸との共有点のx座標を求めよ。(共有点は1つ)'
        : 'x軸との共有点のx座標を求めよ。(小さい方から順に入力)',
    fields: [
      FieldSpec(key: 'x1', type: FieldType.number, label: '小さい方 (または唯一の解)'),
      FieldSpec(key: 'x2', type: FieldType.number, label: '大きい方 (同じ場合は同じ値)'),
    ],
    isFilled: (a) => (a['x1'] ?? '').isNotEmpty && (a['x2'] ?? '').isNotEmpty,
    checkCorrect: (ans) =>
        parseIntField(ans['x1']) == small && parseIntField(ans['x2']) == large,
    explanation: sb.toString(),
  );
}

// =====================================================================
// 単元3: 2次関数のグラフとx軸の共有点の個数
// =====================================================================

Question _unit3Basic(Random rnd) {
  final target = rnd.nextInt(3);
  final abc = _makeDiscriminantCase(rnd, target, [1, -1, 2, -2]);
  final eq = 'y = ${formatQuadratic(abc.a, abc.b, abc.c)}';
  final d = abc.b * abc.b - 4 * abc.a * abc.c;
  String correct;
  if (d > 0) {
    correct = '2個';
  } else if (d == 0) {
    correct = '1個';
  } else {
    correct = '0個';
  }
  return Question(
    equationText: eq,
    instruction: 'このグラフとx軸の共有点の個数を求めよ。',
    fields: [
      FieldSpec(
        key: 'count',
        type: FieldType.select,
        label: '共有点の個数',
        options: const ['2個', '1個', '0個'],
      ),
    ],
    isFilled: (a) => (a['count'] ?? '').isNotEmpty,
    checkCorrect: (a) => a['count'] == correct,
    explanation: _discriminantExplain(
      a: abc.a,
      b: abc.b,
      c: abc.c,
      d: d,
      subject: 'グラフとx軸',
    ),
  );
}

Question _unit3Advanced(Random rnd) {
  final b = randNonZero(rnd, -5, 5) * 2;
  final bound = (b * b) ~/ 4;
  final eq = 'y = ${formatQuadratic(1, b, 0).replaceAll(RegExp(r'\s*\+\s*0$'), '')} + k';
  return buildRangeQuestion(
    rnd: rnd,
    equationText: eq,
    phrase: const RangePhrase(
      gt: '異なる2点で交わる',
      eq: '接する(共有点が1個)',
      lt: '共有点をもたない',
      ge: '共有点をもつ',
    ),
    decreasing: true,
    bound: bound,
    explanationBuilder: (cond, sign) {
      final sb = StringBuffer();
      sb.writeln('判別式 D = b² − 4ac を計算する。(a=1, c=k)');
      final bTerm = b < 0 ? '(${b})²' : '$b²';
      sb.writeln('D = $bTerm − 4×1×k = ${b * b} − 4k');
      if (cond == RangeCondition.eq) {
        sb.writeln('接するのは D = 0 のときなので、');
        sb.writeln('${b * b} − 4k = 0 より k = $bound');
      } else {
        sb.writeln('条件を D の不等式に直し、k について解くと');
        sb.writeln('k $sign $bound');
      }
      return sb.toString();
    },
  );
}

// =====================================================================
// 単元4: 直線と放物線の共有点
// =====================================================================

Question _unit4Basic(Random rnd, {required bool advanced}) {
  final range = advanced ? 8 : 6;
  final b = randRange(rnd, -4, 4);
  final c = randRange(rnd, -6, 6);
  int r1 = randRange(rnd, -range, range);
  int r2 = randRange(rnd, -range, range);
  final wantTangent = advanced && rnd.nextInt(10) < 3;
  if (wantTangent) {
    r2 = r1;
  } else if (r1 == r2) {
    r2 = r1 + (rnd.nextBool() ? 1 : -1);
  }
  final m = b + (r1 + r2);
  final n = c - r1 * r2;

  final parabolaEq = 'y = ${formatQuadratic(1, b, c)}';
  final lineEq = 'y = ${formatLinear(m, n)}';

  final small = min(r1, r2);
  final large = max(r1, r2);
  int yAt(int x) => x * x + b * x + c;
  final ySmall = yAt(small);
  final yLarge = yAt(large);

  final sb = StringBuffer();
  sb.writeln('放物線とyを消去して連立させる。');
  sb.writeln('${formatQuadratic(1, b, c)} = ${formatLinear(m, n)}');
  final bMinusM = b - m;
  final cMinusN = c - n;
  sb.writeln('整理すると ${formatQuadratic(1, bMinusM, cMinusN)} = 0');
  sb.writeln('因数分解すると (x − ($small))(x − ($large)) = 0');
  if (small == large) {
    sb.writeln('よって x = $small (重解、放物線と直線は接する)');
    sb.writeln('直線の式に代入して y = $ySmall');
    sb.writeln('共有点は ($small, $ySmall) の1点。');
  } else {
    sb.writeln('よって x = $small, $large');
    sb.writeln('それぞれ直線の式に代入して y座標を求める。');
    sb.writeln('x=$small のとき y=$ySmall,  x=$large のとき y=$yLarge');
  }

  return Question(
    equationText: '放物線: $parabolaEq\n直線: $lineEq',
    instruction: small == large
        ? '放物線と直線の共有点の座標を求めよ。(共有点は1つ)'
        : '放物線と直線の共有点の座標を求めよ。(xが小さい方から順に入力)',
    fields: [
      FieldSpec(key: 'x1', type: FieldType.number, label: '点1: x座標'),
      FieldSpec(key: 'y1', type: FieldType.number, label: '点1: y座標'),
      FieldSpec(key: 'x2', type: FieldType.number, label: '点2: x座標(同じ場合も入力)'),
      FieldSpec(key: 'y2', type: FieldType.number, label: '点2: y座標(同じ場合も入力)'),
    ],
    isFilled: (a) =>
        (a['x1'] ?? '').isNotEmpty &&
        (a['y1'] ?? '').isNotEmpty &&
        (a['x2'] ?? '').isNotEmpty &&
        (a['y2'] ?? '').isNotEmpty,
    checkCorrect: (ans) =>
        parseIntField(ans['x1']) == small &&
        parseIntField(ans['y1']) == ySmall &&
        parseIntField(ans['x2']) == large &&
        parseIntField(ans['y2']) == yLarge,
    explanation: sb.toString(),
  );
}

Question _unit4Advanced2(Random rnd) {
  // y = x^2 + c と y = mx + k の共有点の個数(kの範囲)
  final c = randRange(rnd, -6, 6);
  final m = randNonZero(rnd, -5, 5) * 2; // 偶数
  final bound = c - (m * m) ~/ 4;
  final parabolaEq = 'y = ${formatQuadratic(1, 0, c)}';
  final lineEq = lineWithK(m);
  final eq = '放物線: $parabolaEq\n直線: $lineEq';

  return buildRangeQuestion(
    rnd: rnd,
    equationText: eq,
    phrase: const RangePhrase(
      gt: '異なる2点で交わる',
      eq: '接する(共有点が1個)',
      lt: '共有点をもたない',
      ge: '共有点をもつ',
    ),
    decreasing: false,
    bound: bound,
    explanationBuilder: (cond, sign) {
      final sb = StringBuffer();
      sb.writeln('yを消去すると x² + (${-m})x + ($c − k) = 0');
      final bCoef = -m;
      sb.writeln('D = ($bCoef)² − 4×1×($c − k) = ${bCoef * bCoef} − 4×$c + 4k');
      sb.writeln('D = ${bCoef * bCoef - 4 * c} + 4k');
      if (cond == RangeCondition.eq) {
        sb.writeln('接するのは D = 0 のときなので、k = $bound');
      } else {
        sb.writeln('条件を D の不等式に直し、k について解くと');
        sb.writeln('k $sign $bound');
      }
      return sb.toString();
    },
  );
}

// =====================================================================
// Unit 定義本体
// =====================================================================

final List<Unit> allUnits = [
  Unit(
    id: 'unit1',
    title: '① 2次方程式の実数解の個数',
    shortDesc: '判別式 D=b²-4ac の符号で判定する',
    icon: Icons.functions,
    color: const Color(0xFF3F6FE0),
    explanation:
        '2次方程式 ax²+bx+c=0 の実数解の個数は、判別式 D = b² − 4ac の符号で決まる。\n'
        '・D > 0 のとき、異なる2つの実数解をもつ(2個)\n'
        '・D = 0 のとき、1つの実数解(重解)をもつ(1個)\n'
        '・D < 0 のとき、実数解をもたない(0個)',
    exampleEquation: '例) x² + 9x + 3 = 0 のとき\nD = 9² − 4×1×3 = 81 − 12 = 69 > 0 → 実数解は2個',
    generateBasic: _unit1Basic,
    generateAdvanced: _unit1Advanced,
  ),
  Unit(
    id: 'unit2',
    title: '② グラフとx軸の共有点のx座標',
    shortDesc: 'y=0とおいた方程式を解いて求める',
    icon: Icons.show_chart,
    color: const Color(0xFF2FA084),
    explanation:
        '2次関数 y=ax²+bx+c のグラフとx軸の共有点のx座標は、y=0 とおいた\n'
        '2次方程式 ax²+bx+c=0 の実数解である。左辺を因数分解して解くとよい。',
    exampleEquation:
        '例) y = x² − 4x + 3 のとき\nx² − 4x + 3 = 0 → (x−1)(x−3)=0 → x=1, 3',
    generateBasic: (rnd) => _unit2Question(rnd, advanced: false),
    generateAdvanced: (rnd) => _unit2Question(rnd, advanced: true),
  ),
  Unit(
    id: 'unit3',
    title: '③ グラフとx軸の共有点の個数',
    shortDesc: '判別式で個数を調べる',
    icon: Icons.filter_3,
    color: const Color(0xFFE0913F),
    explanation:
        '2次関数 y=ax²+bx+c のグラフとx軸の共有点の個数は、2次方程式\n'
        'ax²+bx+c=0 の判別式 D=b²−4ac の符号で決まる（考え方は単元①と同じ）。\n'
        '・D>0 → 2個 (異なる2点で交わる)\n・D=0 → 1個 (接する)\n・D<0 → 0個',
    exampleEquation:
        '例) y = x² − 2x + 3 のとき\nD = (−2)² − 4×1×3 = 4 − 12 = −8 < 0 → 共有点は0個',
    generateBasic: _unit3Basic,
    generateAdvanced: _unit3Advanced,
  ),
  Unit(
    id: 'unit4',
    title: '④ 直線と放物線の共有点',
    shortDesc: '連立方程式を作って求める',
    icon: Icons.swap_calls,
    color: const Color(0xFFA13FE0),
    explanation:
        '放物線 y=ax²+bx+c と直線 y=mx+n の共有点は、2つの式を連立させ、yを\n'
        '消去してできる2次方程式 ax²+(b−m)x+(c−n)=0 を解いて求める。\n'
        '得られたxの値を直線の式に代入するとy座標が求まる。',
    exampleEquation:
        '例) 放物線 y=x²−5x+7, 直線 y=x+2 のとき\nx²−5x+7=x+2 → x²−6x+5=0 → (x−1)(x−5)=0 → x=1,5\n'
        '共有点は (1,3), (5,7)',
    generateBasic: (rnd) => _unit4Basic(rnd, advanced: false),
    generateAdvanced: (rnd) {
      // 発展は「座標を求める(やや難)」と「kの範囲を求める」を半々に出題
      if (rnd.nextBool()) {
        return _unit4Basic(rnd, advanced: true);
      }
      return _unit4Advanced2(rnd);
    },
  ),
];
