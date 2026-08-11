import 'dart:math';
import 'package:flutter/material.dart';
import '../models/quiz_models.dart';
import '../models/unit.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/numeric_input.dart';

enum QuizMode { basic, advanced }

class QuizScreen extends StatefulWidget {
  final Unit unit;
  final QuizMode mode;
  const QuizScreen({super.key, required this.unit, required this.mode});

  static const int questionCount = 5;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final Random _rnd = Random();
  final ProgressService _progress = ProgressService();

  late List<Question> _questions;
  int _index = 0;
  int _correctCount = 0;
  Map<String, String> _answers = {};
  bool _submitted = false;
  bool _lastCorrect = false;

  // 数値入力欄(テンキーで操作する欄)のコントローラ群。
  // key: フィールドキー(x1, y1, bound など)
  final Map<String, NumericFieldController> _controllers = {};
  String? _activeKey;

  @override
  void initState() {
    super.initState();
    _questions = List.generate(
      QuizScreen.questionCount,
      (_) => widget.mode == QuizMode.basic
          ? widget.unit.generateBasic(_rnd)
          : widget.unit.generateAdvanced(_rnd),
    );
    _rebuildControllers();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Question get _current => _questions[_index];

  /// 現在の問題に登場する数値フィールド用のコントローラを作り直す。
  /// (問題が変わっても古いコントローラの内容が残らないようにする)
  void _rebuildControllers() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    for (final field in _current.fields) {
      if (field.type == FieldType.number) {
        final c = NumericFieldController();
        c.addListener(() {
          setState(() => _answers[field.key] = c.value);
        });
        _controllers[field.key] = c;
      }
    }
    // 最初の数値欄を自動でアクティブにして、すぐテンキーで入力できるようにする
    final numberKeys = _current.fields
        .where((f) => f.type == FieldType.number)
        .map((f) => f.key)
        .toList();
    _activeKey = numberKeys.isNotEmpty ? numberKeys.first : null;
  }

  void _submit() {
    final ok = _current.checkCorrect(_answers);
    setState(() {
      _submitted = true;
      _lastCorrect = ok;
      if (ok) _correctCount++;
    });
  }

  void _next() {
    if (_index < _questions.length - 1) {
      setState(() {
        _index++;
        _answers = {};
        _submitted = false;
        _rebuildControllers();
      });
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    if (widget.mode == QuizMode.basic) {
      await _progress.setBasicDone(
          widget.unit.id, _correctCount, _questions.length);
    } else {
      await _progress.setAdvancedDone(
          widget.unit.id, _correctCount, _questions.length);
    }
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              _correctCount == _questions.length
                  ? Icons.emoji_events
                  : Icons.flag,
              color: widget.unit.color,
            ),
            const SizedBox(width: 10),
            const Text('結果'),
          ],
        ),
        content: Text(
          '${_questions.length}問中 $_correctCount問 正解でした。',
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          if (widget.mode == QuizMode.basic)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _restart();
              },
              child: const Text('もう一度'),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: widget.unit.color),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('単元一覧へ戻る'),
          ),
        ],
      ),
    );
  }

  void _restart() {
    setState(() {
      _questions = List.generate(
        QuizScreen.questionCount,
        (_) => widget.mode == QuizMode.basic
            ? widget.unit.generateBasic(_rnd)
            : widget.unit.generateAdvanced(_rnd),
      );
      _index = 0;
      _correctCount = 0;
      _answers = {};
      _submitted = false;
      _rebuildControllers();
    });
  }

  bool get _hasNumericField =>
      _current.fields.any((f) => f.type == FieldType.number);

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    final isAdvanced = widget.mode == QuizMode.advanced;
    final q = _current;
    final filled = q.isFilled(_answers);

    return Scaffold(
      appBar: AppBar(
        title: Text('${unit.title} ${isAdvanced ? "(発展)" : "(基本)"}'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProgressBar(unit.color),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Card(
                                  color: unit.color.withValues(alpha: 0.06),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Text(
                                      q.equationText,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  q.instruction,
                                  style: const TextStyle(
                                      fontSize: 16, height: 1.5),
                                ),
                                const SizedBox(height: 20),
                                ..._buildFields(q, unit.color),
                                if (_submitted) ...[
                                  const SizedBox(height: 20),
                                  _buildResultCard(unit.color),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (!_submitted && _hasNumericField) ...[
                          const SizedBox(width: 20),
                          SizedBox(
                            width: 260,
                            child: NumericKeypad(
                              color: unit.color,
                              enabled: !_submitted,
                              activeController: _activeKey == null
                                  ? null
                                  : _controllers[_activeKey],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildBottomButton(unit.color, filled),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '問題 ${_index + 1} / ${_questions.length}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            Text(
              '正解数: $_correctCount',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: (_index) / _questions.length,
            minHeight: 8,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }

  /// タップして選択できる数値解答欄(テンキー連動)を1つ作る。
  Widget _numBox(String key, Color color) {
    final controller = _controllers[key]!;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return NumericAnswerBox(
          controller: controller,
          active: _activeKey == key,
          enabled: !_submitted,
          color: color,
          onTap: () => setState(() => _activeKey = key),
        );
      },
    );
  }

  List<Widget> _buildFields(Question q, Color color) {
    final keys = q.fields.map((f) => f.key).toSet();

    // 「kの値の範囲」を答える問題(sign + bound の2フィールド)は、
    // "k [記号] [値]" の1行にまとめて表示することで答え方を分かりやすくする。
    if (keys.length == 2 && keys.contains('sign') && keys.contains('bound')) {
      return [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _buildKRangeRow(color),
        ),
      ];
    }

    // 座標(x, y)を答える問題は、"( x , y )" の形を見せることで
    // 座標の形式を意識しながら値を入力できるようにする。
    final hasPoint1 = keys.contains('x1') && keys.contains('y1');
    final hasPoint2 = keys.contains('x2') && keys.contains('y2');
    if (hasPoint1) {
      final widgets = <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildCoordinateRow(
            label: hasPoint2 ? '共有点1' : '共有点',
            xKey: 'x1',
            yKey: 'y1',
            color: color,
          ),
        ),
      ];
      if (hasPoint2) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _buildCoordinateRow(
            label: '共有点2',
            xKey: 'x2',
            yKey: 'y2',
            color: color,
          ),
        ));
      }
      return widgets;
    }

    // それ以外(単元②の x座標のみ、選択式の個数問題など)
    final widgets = <Widget>[];
    for (final field in q.fields) {
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field.label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            field.type == FieldType.number
                ? _numBox(field.key, color)
                : _SelectField(
                    options: field.options ?? const [],
                    selected: _answers[field.key],
                    enabled: !_submitted,
                    color: color,
                    onSelected: (v) => setState(() => _answers[field.key] = v),
                  ),
          ],
        ),
      ));
    }
    return widgets;
  }

  Widget _buildCoordinateRow({
    required String label,
    required String xKey,
    required String yKey,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '(',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                  color: color,
                ),
              ),
              const SizedBox(width: 8),
              _numBox(xKey, color),
              const SizedBox(width: 10),
              Text(
                ',',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              _numBox(yKey, color),
              const SizedBox(width: 8),
              Text(
                ')',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKRangeRow(Color color) {
    const signOptions = ['<', '>', '≦', '≧', '='];
    final currentSign = _answers['sign'];
    final boundController = _controllers['bound'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '答え方: 「k」に続けて記号を選び、テンキーで値を入力してね',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 10,
          children: [
            // 固定の "k"
            Container(
              width: 52,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'k',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            // 記号選択(5択)
            for (final opt in signOptions)
              _SignButton(
                label: opt,
                selected: currentSign == opt,
                enabled: !_submitted,
                color: color,
                onTap: () => setState(() => _answers['sign'] = opt),
              ),
            const SizedBox(width: 6),
            _numBox('bound', color),
          ],
        ),
        const SizedBox(height: 14),
        // 選んだ記号と入力した値から、今の解答がどんな式になっているかを
        // その場で表示する。式の意味を意識しながら入力できるようにする。
        if (boundController != null)
          AnimatedBuilder(
            animation: boundController,
            builder: (context, _) {
              final boundText = boundController.displayText;
              final hasAnswer = currentSign != null && boundText.isNotEmpty;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: hasAnswer
                      ? color.withValues(alpha: 0.08)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasAnswer ? color : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'あなたの答え: ',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      hasAnswer ? 'k $currentSign $boundText' : 'k ? ?',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: hasAnswer ? color : Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildResultCard(Color color) {
    final ok = _lastCorrect;
    return Card(
      color: ok
          ? AppTheme.correctColor.withValues(alpha: 0.08)
          : AppTheme.wrongColor.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ok ? Icons.check_circle : Icons.cancel,
                  color: ok ? AppTheme.correctColor : AppTheme.wrongColor,
                ),
                const SizedBox(width: 8),
                Text(
                  ok ? '正解！' : '不正解',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: ok ? AppTheme.correctColor : AppTheme.wrongColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '【解説】',
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
            const SizedBox(height: 6),
            Text(
              _current.explanation,
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton(Color color, bool filled) {
    if (!_submitted) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: color),
          onPressed: filled ? _submit : null,
          child: const Text('解答する'),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: color),
        onPressed: _next,
        child: Text(
          _index < _questions.length - 1 ? '次の問題へ' : '結果を見る',
        ),
      ),
    );
  }
}

/// 記号・不等号などの選択ボタン(k の範囲問題で使用)
class _SignButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  const _SignButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color : const Color(0xFFF0F2FA),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 52,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : Colors.grey.shade300,
              width: 2,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }
}

/// 個数の判定など、選択肢から選ぶ形式の解答欄
class _SelectField extends StatelessWidget {
  final List<String> options;
  final String? selected;
  final bool enabled;
  final Color color;
  final ValueChanged<String> onSelected;

  const _SelectField({
    required this.options,
    required this.selected,
    required this.enabled,
    required this.color,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((opt) {
        final isSelected = selected == opt;
        return ChoiceChip(
          label: Text(
            opt,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.black87,
            ),
          ),
          selected: isSelected,
          onSelected: enabled ? (_) => onSelected(opt) : null,
          selectedColor: color,
          backgroundColor: const Color(0xFFF0F2FA),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        );
      }).toList(),
    );
  }
}
