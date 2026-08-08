import 'package:shared_preferences/shared_preferences.dart';

/// 各単元の学習進捗を管理するサービス。
/// SharedPreferences を用いてローカルに保存する。
class ProgressService {
  static const _basicPrefix = 'basic_done_';
  static const _advancedPrefix = 'advanced_done_';
  static const _basicScorePrefix = 'basic_score_';
  static const _advancedScorePrefix = 'advanced_score_';

  Future<bool> isBasicDone(String unitId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_basicPrefix$unitId') ?? false;
  }

  Future<bool> isAdvancedDone(String unitId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_advancedPrefix$unitId') ?? false;
  }

  Future<void> setBasicDone(String unitId, int correct, int total) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_basicPrefix$unitId', true);
    await prefs.setString('$_basicScorePrefix$unitId', '$correct/$total');
  }

  Future<void> setAdvancedDone(String unitId, int correct, int total) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_advancedPrefix$unitId', true);
    await prefs.setString('$_advancedScorePrefix$unitId', '$correct/$total');
  }

  Future<String?> basicScore(String unitId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_basicScorePrefix$unitId');
  }

  Future<String?> advancedScore(String unitId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_advancedScorePrefix$unitId');
  }

  Future<void> resetAll(List<String> unitIds) async {
    final prefs = await SharedPreferences.getInstance();
    for (final id in unitIds) {
      await prefs.remove('$_basicPrefix$id');
      await prefs.remove('$_advancedPrefix$id');
      await prefs.remove('$_basicScorePrefix$id');
      await prefs.remove('$_advancedScorePrefix$id');
    }
  }
}
