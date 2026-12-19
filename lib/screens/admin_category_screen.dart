import 'package:flutter/material.dart';

import '../constants/categories.dart';
import '../services/app_i18n.dart';
import '../services/category_catalog.dart';
import '../widgets/category_icon.dart';
import '../widgets/category_status.dart';
import '../widgets/report_widgets.dart';
import '../widgets/responsive_layout.dart';

class AdminCategoryScreen extends StatefulWidget {
  const AdminCategoryScreen({super.key});

  @override
  State<AdminCategoryScreen> createState() => _AdminCategoryScreenState();
}

class _AdminCategoryScreenState extends State<AdminCategoryScreen> {
  final _name = TextEditingController();
  final _catalog = CategoryCatalog.instance;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _catalog.addListener(_onCatalog);
    _catalog.start();
  }

  @override
  void dispose() {
    _catalog.removeListener(_onCatalog);
    _name.dispose();
    super.dispose();
  }

  void _onCatalog() {
    if (mounted) setState(() {});
  }

  Future<void> _delete(ExpenseCategory category) async {
    if (isCategoryUnavailable(category.id)) return;
    try {
      await _catalog.deleteCategory(category.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not save category. Check Firebase rules.');
    }
  }

  Future<void> _add() async {
    final error = _catalog.validateName(_name.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _catalog.addCategory(_name.text);
      if (!mounted) return;
      _name.clear();
      setState(() => _saving = false);
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save category. Check Firebase rules.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cats = expenseCategories;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        title: Text(
          AppI18n.t(context, en: 'Add Category', ar: 'إضافة فئة'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxW = responsiveContentMaxWidth(
                  MediaQuery.sizeOf(context).width,
                );
                return SizedBox(
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  child: SingleChildScrollView(
                    primary: false,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxW),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                    Text(
                      AppI18n.t(
                        context,
                        en: 'Existing Categories',
                        ar: 'الفئات الحالية',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppI18n.t(
                        context,
                        en: '${cats.length} categories',
                        ar: '${cats.length} فئات',
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final cat in cats)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: scheme.outline.withValues(
                              alpha: dark ? 0.24 : 0.14,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            CategoryIcon(cat.id, cat.color, 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: CategoryNameLine(
                                name: cat.label(context),
                                categoryId: cat.id,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            if (!isCategoryUnavailable(cat.id))
                              IconButton(
                                tooltip: AppI18n.t(context, en: 'Delete', ar: 'حذف'),
                                onPressed: () => _delete(cat),
                                icon: Icon(Icons.delete_outline, color: scheme.error),
                              ),
                          ],
                        ),
                      ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: responsiveContentMaxWidth(
                  MediaQuery.sizeOf(context).width,
                ),
              ),
              child: Material(
                color: Theme.of(context).cardColor,
                elevation: 8,
                shadowColor: Colors.black.withValues(alpha: 0.08),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    14,
                    16,
                    14 + MediaQuery.paddingOf(context).bottom,
                  ),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _name,
                        enabled: !_saving,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _add(),
                        decoration: InputDecoration(
                          hintText: AppI18n.t(
                            context,
                            en: 'Category Name',
                            ar: 'اسم الفئة',
                          ),
                          errorText: _error,
                        ),
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                      ),
                      const SizedBox(height: 12),
                      FinancePrimaryButton(
                        label: AppI18n.t(
                          context,
                          en: 'Add',
                          ar: 'إضافة',
                        ),
                        onPressed: _saving ? null : _add,
                        expand: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
