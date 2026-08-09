import 'package:flutter/material.dart';

/// 数値入力欄の状態を保持するコントローラ。
/// 画面下部のテンキーのタップで数字を追加し、"-"キーで先頭に負の符号を付ける。
/// (電卓ではなく手書きの感覚に合わせ、"-"は常に先頭に付く記号として扱う。
///  もう一度押すと符号を取り消せる。ネイティブのキーボードを一切使わないため、
///  端末によって"-"が打てない、全角が混入するといった問題が起きない)
class NumericFieldController extends ChangeNotifier {
  String _digits;
  bool _negative;

  static const int maxDigits = 4;

  NumericFieldController({String initial = ''})
      : _negative = initial.startsWith('-'),
        _digits = initial.startsWith('-') ? initial.substring(1) : initial;

  bool get isEmpty => _digits.isEmpty;

  /// 採点用の値(符号付きの文字列)。数字が1つも入力されていない場合は
  /// "-" だけの状態でも未入力として扱う(空文字を返す)。
  String get value => _digits.isEmpty ? '' : (_negative ? '-$_digits' : _digits);

  /// 画面表示用のテキスト。数字がまだ無くても "-" だけ押した状態を
  /// 見せることで、次に数字を打てば負の数になることが分かるようにする。
  String get displayText {
    if (_digits.isEmpty) return _negative ? '-' : '';
    return _negative ? '-$_digits' : _digits;
  }

  void appendDigit(String d) {
    if (_digits.length >= maxDigits) return;
    if (_digits == '0') {
      _digits = d;
    } else {
      _digits += d;
    }
    notifyListeners();
  }

  void backspace() {
    if (_digits.isNotEmpty) {
      _digits = _digits.substring(0, _digits.length - 1);
    } else if (_negative) {
      _negative = false;
    }
    notifyListeners();
  }

  /// "-" キー: 先頭に負の符号を付ける(手書き感覚)。
  /// すでに負になっている場合はもう一度押すと符号を取り消す。
  void toggleSign() {
    _negative = !_negative;
    notifyListeners();
  }
}

/// タップして選択し、画面下部のテンキーで数字を入力する解答欄。
/// アクティブな状態は枠線の色とカーソル表示で示す。
class NumericAnswerBox extends StatelessWidget {
  final NumericFieldController controller;
  final bool active;
  final bool enabled;
  final Color color;
  final double width;
  final double height;
  final VoidCallback onTap;

  const NumericAnswerBox({
    super.key,
    required this.controller,
    required this.active,
    required this.enabled,
    required this.color,
    required this.onTap,
    this.width = 92,
    this.height = 60,
  });

  @override
  Widget build(BuildContext context) {
    final text = controller.displayText;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.10) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? color : Colors.grey.shade300,
            width: active ? 3 : 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text.isEmpty ? '?' : text,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: text.isEmpty ? Colors.grey.shade400 : color,
              ),
            ),
            if (active && enabled) ...[
              const SizedBox(width: 4),
              Container(width: 2, height: 26, color: color),
            ],
          ],
        ),
      ),
    );
  }
}

/// 画面下部に常時表示する電卓風のテンキー。
/// アクティブな解答欄に対して数字入力・符号切り替え・1文字削除を行う。
class NumericKeypad extends StatelessWidget {
  final Color color;
  final bool enabled;
  final NumericFieldController? activeController;

  const NumericKeypad({
    super.key,
    required this.color,
    required this.enabled,
    required this.activeController,
  });

  void _onKey(String key) {
    final c = activeController;
    if (c == null) return;
    if (key == '-') {
      c.toggleSign();
    } else if (key == '⌫') {
      c.backspace();
    } else {
      c.appendDigit(key);
    }
  }

  @override
  Widget build(BuildContext context) {
    const keys = ['7', '8', '9', '4', '5', '6', '1', '2', '3', '-', '0', '⌫'];
    final isEnabled = enabled && activeController != null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.dialpad, size: 16, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text(
                isEnabled ? 'テンキーで入力してね' : '上の入力欄をタップしてね',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.6,
            children: keys.map((k) {
              final isSpecial = k == '-' || k == '⌫';
              return Material(
                color: !isEnabled
                    ? Colors.grey.shade100
                    : (isSpecial ? color.withValues(alpha: 0.12) : Colors.white),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: isEnabled ? () => _onKey(k) : null,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      k,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: !isEnabled
                            ? Colors.grey.shade400
                            : (isSpecial ? color : Colors.black87),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
