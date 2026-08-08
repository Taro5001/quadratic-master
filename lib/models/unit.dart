import 'dart:math';
import 'package:flutter/material.dart';
import 'quiz_models.dart';

class Unit {
  final String id;
  final String title;
  final String shortDesc;
  final IconData icon;
  final Color color;
  final String explanation; // 簡単な解説(復習テキスト)
  final String exampleEquation; // 解説に載せる例の式
  final Question Function(Random rnd) generateBasic;
  final Question Function(Random rnd) generateAdvanced;

  const Unit({
    required this.id,
    required this.title,
    required this.shortDesc,
    required this.icon,
    required this.color,
    required this.explanation,
    required this.exampleEquation,
    required this.generateBasic,
    required this.generateAdvanced,
  });
}
