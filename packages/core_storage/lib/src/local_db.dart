import 'package:hive_ce/hive.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

class LocalDB {
  static Future<void> init() => Hive.initFlutter();

  final List<BoxBase<dynamic>> _boxes = [];

  Future<Box<T>> openBox<T>(String name) async {
    final box = await Hive.openBox<T>(name);
    if (!_boxes.contains(box)) _boxes.add(box);
    return box;
  }

  Future<void> clearAll() async {
    for (final box in _boxes) {
      if (box.isOpen) await box.clear();
    }
  }
}
