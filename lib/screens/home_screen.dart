import 'package:flutter/material.dart';
import '../data/units_data.dart';
import '../models/unit.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import 'unit_intro_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ProgressService _progress = ProgressService();
  Map<String, bool> _basicDone = {};
  Map<String, bool> _advancedDone = {};
  Map<String, String?> _basicScore = {};
  Map<String, String?> _advancedScore = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProgress());
  }

  Future<void> _loadProgress() async {
    final basic = <String, bool>{};
    final adv = <String, bool>{};
    final basicScore = <String, String?>{};
    final advScore = <String, String?>{};
    for (final unit in allUnits) {
      basic[unit.id] = await _progress.isBasicDone(unit.id);
      adv[unit.id] = await _progress.isAdvancedDone(unit.id);
      basicScore[unit.id] = await _progress.basicScore(unit.id);
      advScore[unit.id] = await _progress.advancedScore(unit.id);
    }
    if (!mounted) return;
    setState(() {
      _basicDone = basic;
      _advancedDone = adv;
      _basicScore = basicScore;
      _advancedScore = advScore;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 1100 ? 2 : 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '2次関数 復習ドリル',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
        ),
        actions: [
          IconButton(
            tooltip: '進捗をリセット',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('進捗をリセットしますか？'),
                  content: const Text('すべての単元の学習記録が消去されます。'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('キャンセル'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('リセット'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await _progress.resetAll(allUnits.map((u) => u.id).toList());
                _loadProgress();
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeaderCard(),
                    const SizedBox(height: 24),
                    Text(
                      '4つの単元を復習しよう',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '各単元は「解説 → 基本問題」の順に進みます。早く終わった人は発展問題にも挑戦しよう。',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: allUnits.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: crossAxisCount == 2 ? 2.6 : 3.0,
                        crossAxisSpacing: 20,
                        mainAxisSpacing: 20,
                      ),
                      itemBuilder: (context, index) {
                        final unit = allUnits[index];
                        return _UnitCard(
                          unit: unit,
                          basicDone: _basicDone[unit.id] ?? false,
                          advancedDone: _advancedDone[unit.id] ?? false,
                          basicScore: _basicScore[unit.id],
                          advancedScore: _advancedScore[unit.id],
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => UnitIntroScreen(unit: unit),
                              ),
                            );
                            _loadProgress();
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeaderCard() {
    final doneCount = allUnits.where((u) => _basicDone[u.id] == true).length;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, Color(0xFF6A7CF0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const Icon(Icons.school, color: Colors.white, size: 48),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '夏休み明けの復習',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '1学期末に学んだ4単元を確認しよう(基本 $doneCount/${allUnits.length} 完了)',
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitCard extends StatelessWidget {
  final Unit unit;
  final bool basicDone;
  final bool advancedDone;
  final String? basicScore;
  final String? advancedScore;
  final VoidCallback onTap;

  const _UnitCard({
    required this.unit,
    required this.basicDone,
    required this.advancedDone,
    required this.basicScore,
    required this.advancedScore,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: unit.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(unit.icon, color: unit.color, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      unit.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      unit.shortDesc,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _StatusChip(
                          label: basicDone ? '基本 済(${basicScore ?? ''})' : '基本 未',
                          done: basicDone,
                          color: unit.color,
                        ),
                        const SizedBox(width: 8),
                        _StatusChip(
                          label:
                              advancedDone ? '発展 済(${advancedScore ?? ''})' : '発展 未',
                          done: advancedDone,
                          color: unit.color,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool done;
  final Color color;
  const _StatusChip({required this.label, required this.done, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: done ? color.withValues(alpha: 0.15) : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: done ? color : Colors.grey.shade600,
        ),
      ),
    );
  }
}
