import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../constants/categories.dart';
import '../constants/category_style.dart';

const _duplicateMessage = 'This category already exists.';

class CategoryCatalog extends ChangeNotifier {
  CategoryCatalog._();

  static final CategoryCatalog instance = CategoryCatalog._();

  StreamSubscription<DatabaseEvent>? _sub;
  List<ExpenseCategory> _custom = const [];

  DatabaseReference get _db => FirebaseDatabase.instance.ref();
  DatabaseReference get _categories => _db.child('expenseCategories');
  DatabaseReference get _names => _db.child('expenseCategoryNames');

  List<ExpenseCategory> get custom => _custom;

  List<ExpenseCategory> get all => expenseCategories;

  static String nameKey(String name) {
    var key = name.trim().toLowerCase();
    key = key
        .replaceAll('.', '_')
        .replaceAll('#', '_')
        .replaceAll(r'$', '_')
        .replaceAll('[', '_')
        .replaceAll(']', '_')
        .replaceAll('/', '_');
    return key;
  }

  Future<void> start() async {
    if (Firebase.apps.isEmpty) return;
    if (_sub != null) return;
    _sub = _categories.onValue.listen((event) {
      _applySnapshot(event.snapshot.value);
      notifyListeners();
    });
  }

  void _applySnapshot(Object? value) {
    final custom = <ExpenseCategory>[];
    final overrides = <String, ExpenseCategory>{};
    final deleted = <String>{};
    if (value is Map) {
      value.forEach((key, dynamic raw) {
        if (raw is! Map) return;
        final row = raw.map((k, dynamic v) => MapEntry(k.toString(), v));
        final id = key.toString().trim().toLowerCase();
        if (id.isEmpty) return;
        final inactive = row['deleted'] == true || row['isActive'] == false;
        if (inactive) deleted.add(id);
        final name = (row['name'] as String?)?.trim() ?? '';
        if (name.isEmpty && !kExpenseCategoryIds.contains(id)) return;
        final colorValue = row['color'];
        Color color;
        ExpenseCategory? builtin;
        for (final cat in kExpenseCategories) {
          if (cat.id == id) {
            builtin = cat;
            break;
          }
        }
        if (builtin != null) {
          if (colorValue is int) {
            color = Color(colorValue);
          } else if (colorValue is num) {
            color = Color(colorValue.toInt());
          } else {
            color = builtin.color;
          }
        } else {
          color = goldenAngleColor(custom.length + 12);
        }
        final iconRaw = (row['icon'] as String?)?.trim() ?? '';
        final shapeRaw = row['shape'];
        final derived = stableStyleIndex(id);
        final iconKey = iconRaw.isNotEmpty
            ? iconRaw
            : (builtin != null
                ? builtin.id
                : customIconKeyForIndex(derived));
        final shapeIndex = shapeRaw is int
            ? shapeRaw
            : (shapeRaw is num
                ? shapeRaw.toInt()
                : (builtin?.resolvedShapeIndex ?? derived % 10));
        final storedName = name.isEmpty ? (builtin?.en ?? id) : name;
        final base = builtin;
        final keepBuiltinCopy =
            base != null && (name.isEmpty || name == base.en);
        final cat = ExpenseCategory(
          id: id,
          en: keepBuiltinCopy ? base.en : storedName,
          ar: keepBuiltinCopy ? base.ar : storedName,
          shortEn: keepBuiltinCopy ? base.shortEn : storedName,
          shortAr: keepBuiltinCopy ? base.shortAr : storedName,
          color: color,
          iconKey: iconKey,
          shapeIndex: shapeIndex,
        );
        if (kExpenseCategoryIds.contains(id)) {
          overrides[id] = cat;
        } else {
          custom.add(cat);
        }
      });
      custom.sort((a, b) => a.en.toLowerCase().compareTo(b.en.toLowerCase()));
    }
    _custom = custom;
    setCategoryCatalogState(
      custom: custom,
      overrides: overrides,
      deletedIds: deleted,
    );
  }

  ExpenseCategory? _visibleById(String id) {
    for (final cat in expenseCategories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  String _slug(String name) {
    var slug = name.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    slug = slug.replaceAll(RegExp(r'^_+|_+$'), '');
    if (slug.isEmpty) slug = 'category';
    if (kExpenseCategoryIds.contains(slug) || expenseCategoryById(slug) != null) {
      slug = 'custom_$slug';
    }
    var id = slug;
    var n = 2;
    while (expenseCategoryById(id) != null) {
      id = '${slug}_$n';
      n += 1;
    }
    return id;
  }

  String? validateName(String raw, {String? ignoreId}) {
    final name = raw.trim();
    if (name.isEmpty) return 'Enter a category name.';
    final key = nameKey(name);
    for (final cat in expenseCategories) {
      if (ignoreId != null && cat.id == ignoreId) continue;
      if (nameKey(cat.en) == key || nameKey(cat.ar) == key) {
        return _duplicateMessage;
      }
      if (nameKey(cat.shortEn) == key || nameKey(cat.shortAr) == key) {
        return _duplicateMessage;
      }
    }
    return null;
  }

  Future<void> _assertNameFree(String key, {String? ignoreId}) async {
    try {
      final snap = await _names.child(key).get();
      if (!snap.exists) return;
      final existing = snap.value?.toString() ?? '';
      if (existing.isNotEmpty && existing != ignoreId) {
        throw const FormatException(_duplicateMessage);
      }
    } on FormatException {
      rethrow;
    } catch (_) {}
  }

  Future<void> _syncNameIndex({
    required String id,
    required String newKey,
    String? oldKey,
  }) async {
    try {
      final updates = <String, Object?>{
        'expenseCategoryNames/$newKey': id,
      };
      if (oldKey != null && oldKey != newKey) {
        updates['expenseCategoryNames/$oldKey'] = null;
      }
      await _db.update(updates);
    } catch (_) {}
  }

  Future<String> addCategory(String raw) async {
    final error = validateName(raw);
    if (error != null) throw FormatException(error);
    final name = raw.trim();
    final key = nameKey(name);
    await _assertNameFree(key);
    final id = _slug(name);
    final index = expenseCategories.length;
    final color = goldenAngleColor(index);
    final icon = customIconKeyForIndex(index);
    final shape = index % 10;
    await _categories.child(id).set({
      'name': name,
      'color': color.toARGB32(),
      'icon': icon,
      'shape': shape,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    await _syncNameIndex(id: id, newKey: key);
    return id;
  }

  Future<void> renameCategory({
    required String id,
    required String raw,
  }) async {
    final current = _visibleById(id);
    if (current == null) {
      throw const FormatException('Category not found.');
    }
    final error = validateName(raw, ignoreId: id);
    if (error != null) throw FormatException(error);
    final name = raw.trim();
    final newKey = nameKey(name);
    final oldKey = nameKey(current.en);
    await _assertNameFree(newKey, ignoreId: id);
    await _categories.child(id).update({
      'name': name,
      'color': current.color.toARGB32(),
      'icon': current.resolvedIconKey,
      'shape': current.resolvedShapeIndex,
    });
    await _syncNameIndex(id: id, newKey: newKey, oldKey: oldKey);
  }

  Future<void> deleteCategory(String id) async {
    final current = _visibleById(id);
    if (current == null || isCategoryUnavailable(id)) return;
    await _categories.child(id).update({
      'name': current.en,
      'color': current.color.toARGB32(),
      'icon': current.resolvedIconKey,
      'shape': current.resolvedShapeIndex,
      'deleted': true,
      'isActive': false,
    });
    await _syncNameIndex(id: id, newKey: nameKey(current.en));
  }
}
