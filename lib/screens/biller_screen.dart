import 'package:flutter/material.dart';

import '../constants/biller_categories.dart';
import '../constants/categories.dart';
import '../models/admin_models.dart';
import '../services/admin_services.dart';
import '../services/app_i18n.dart';
import '../services/category_catalog.dart';
import '../theme/app_colors.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/category_icon.dart';
import '../widgets/category_status.dart';
import './biller_form_screen.dart';

class BillerScreen extends StatefulWidget {
  const BillerScreen({super.key});

  @override
  State<BillerScreen> createState() => _BillerScreenState();
}

class _BillerScreenState extends State<BillerScreen> {
  final _billerService = BillerService();
  final _userService = AdminUserService();
  final _newCategory = TextEditingController();
  List<BillerModel> billerList = [];
  bool isLoading = true;
  bool _adding = false;
  bool _showAddForm = false;
  String errorMessage = '';
  String? _addError;

  @override
  void initState() {
    super.initState();
    CategoryCatalog.instance.addListener(_onCatalog);
    CategoryCatalog.instance.start();
    loadBillers();
  }

  @override
  void dispose() {
    CategoryCatalog.instance.removeListener(_onCatalog);
    _newCategory.dispose();
    super.dispose();
  }

  void _onCatalog() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> loadBillers() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final list = await _billerService.loadBillerList();
      final users = await _userService.loadUserList();
      final adminUids = {
        for (final user in users)
          if (user.isAdmin) user.uid,
      };
      if (!mounted) return;
      setState(() {
        billerList = [
          for (final biller in list)
            if (biller.isAdminBiller || adminUids.contains(biller.ownerUserId))
              biller,
        ];
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Could not load billers. Check Firebase rules.';
      });
    }
  }

  Future<void> openAdd() async {
    if (_adding) return;
    final message = CategoryCatalog.instance.validateName(_newCategory.text);
    if (message != null) {
      setState(() => _addError = message);
      return;
    }
    setState(() {
      _adding = true;
      _addError = null;
    });
    try {
      await CategoryCatalog.instance.addCategory(_newCategory.text);
      if (!mounted) return;
      _newCategory.clear();
      setState(() {
        _adding = false;
        _showAddForm = false;
        _addError = null;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _adding = false;
        _addError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _adding = false;
        _addError = 'Could not save category. Check Firebase rules.';
      });
    }
  }

  void _cancelAdd() {
    _newCategory.clear();
    setState(() {
      _showAddForm = false;
      _addError = null;
      _adding = false;
    });
  }

  Future<void> openEditCategory(ExpenseCategory category) async {
    await showDialog<bool>(
      context: context,
      builder: (ctx) => _EditCategoryDialog(category: category),
    );
  }

  Future<void> deleteCategory(ExpenseCategory category) async {
    final ok = await ConfirmDialog.show(
      context,
      message: 'Delete ${category.en}?',
    );
    if (!ok) return;
    try {
      await CategoryCatalog.instance.deleteCategory(category.id);
      if (mounted) setState(() {});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppI18n.t(
              context,
              en: 'Could not delete this category.',
              ar: 'تعذر حذف هذه الفئة.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> openEdit(BillerModel biller) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => BillerFormScreen(biller: biller)),
    );
    if (saved == true) await loadBillers();
  }

  Future<void> deleteBiller(BillerModel biller) async {
    final ok = await ConfirmDialog.show(
      context,
      message: 'Delete ${biller.name}?',
    );
    if (!ok) return;
    try {
      await _billerService.deleteBiller(biller.id);
      await loadBillers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppI18n.t(context, en: 'Could not delete this biller.', ar: 'تعذر حذف هذه الجهة.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(errorMessage, textAlign: TextAlign.center),
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final twoCols = width >= 360;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            AppI18n.t(context, en: 'Categories', ar: 'الفئات'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _adding
                          ? null
                          : () => setState(() => _showAddForm = true),
                      icon: const Icon(Icons.add_rounded, size: 22),
                      label: Text(
                        AppI18n.t(context, en: 'Add Category', ar: 'إضافة فئة'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.homeIncome,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppColors.homeIncome.withValues(alpha: 0.45),
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                    ),
                  ),
                  if (_showAddForm) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _newCategory,
                      enabled: !_adding,
                      autofocus: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => openAdd(),
                      decoration: InputDecoration(
                        hintText: AppI18n.t(
                          context,
                          en: 'Category Name',
                          ar: 'اسم الفئة',
                        ),
                        errorText: _addError,
                        isDense: true,
                      ),
                      onChanged: (_) {
                        if (_addError != null) {
                          setState(() => _addError = null);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: ElevatedButton(
                              onPressed: _adding ? null : openAdd,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.homeIncome,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              child: Text(
                                AppI18n.t(context, en: 'Add', ar: 'إضافة'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton(
                              onPressed: _adding ? null : _cancelAdd,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: scheme.onSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              child: Text(
                                AppI18n.t(context, en: 'Cancel', ar: 'إلغاء'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Builder(
            builder: (context) {
              final cats = expenseCategories;
              if (cats.isEmpty) {
                return Center(
                  child: Text(
                    AppI18n.t(context, en: 'Nothing here yet', ar: 'لا يوجد شيء هنا بعد'),
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                );
              }
              final cols = width >= 700 ? 3 : (twoCols ? 2 : 1);
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: cols >= 2 ? 1.15 : 2.4,
                ),
                itemCount: cats.length + billerList.length,
                itemBuilder: (context, index) {
                  if (index < cats.length) {
                    final cat = cats[index];
                    return _BillerCard(
                      title: cat.label(context),
                      subtitle: isCategoryUnavailable(cat.id)
                          ? AppI18n.t(context, en: 'Unavailable', ar: 'غير متاح')
                          : AppI18n.t(
                              context,
                              en: 'Category',
                              ar: 'فئة',
                            ),
                      iconCategoryId: cat.id,
                      faded: isCategoryUnavailable(cat.id),
                      dark: dark,
                      compact: true,
                      onEdit: isCategoryUnavailable(cat.id)
                          ? null
                          : () => openEditCategory(cat),
                      onDelete: isCategoryUnavailable(cat.id)
                          ? null
                          : () => deleteCategory(cat),
                    );
                  }
                  final biller = billerList[index - cats.length];
                  return _BillerCard(
                    title: biller.name,
                    subtitle: localizedBillerCategory(context, biller.category),
                    iconCategoryId:
                        resolveBillerCategoryId(biller.category) ??
                            biller.category,
                    faded: isCategoryUnavailable(
                      resolveBillerCategoryId(biller.category) ?? biller.category,
                    ),
                    dark: dark,
                    compact: true,
                    onEdit: () => openEdit(biller),
                    onDelete: () => deleteBiller(biller),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BillerCard extends StatelessWidget {
  const _BillerCard({
    required this.title,
    required this.subtitle,
    required this.iconCategoryId,
    required this.dark,
    this.compact = false,
    this.faded = false,
    this.onEdit,
    this.onDelete,
  });

  final String title;
  final String subtitle;
  final String iconCategoryId;
  final bool dark;
  final bool compact;
  final bool faded;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final catId = iconCategoryId;
    final accent = categoryTileColor(catId);
    final fill = Color.alphaBlend(
      accent.withValues(alpha: dark ? 0.22 : 0.14),
      scheme.surface,
    );
    final pad = compact ? 8.0 : 12.0;
    final iconSize = compact ? 32.0 : 44.0;
    final card = Container(
      padding: EdgeInsets.fromLTRB(pad, compact ? 10 : 14, pad, compact ? 4 : 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: dark ? 0.28 : 0.16)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: dark ? 0.12 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CategoryIcon(
            catId,
            accent,
            iconSize,
            fadeWhenUnavailable: !faded,
          ),
          SizedBox(height: compact ? 6 : 10),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: compact ? 12 : 14,
              color: scheme.onSurface,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: accent,
              height: 1.2,
            ),
          ),
          const Spacer(),
          if (onEdit != null || onDelete != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (onEdit != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: AppI18n.t(context, en: 'Edit', ar: 'تعديل'),
                    icon: Icon(
                      Icons.edit_outlined,
                      size: compact ? 18 : 24,
                      color: scheme.onSurfaceVariant,
                    ),
                    onPressed: onEdit,
                  ),
                if (onDelete != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: AppI18n.t(context, en: 'Delete', ar: 'حذف'),
                    icon: Icon(
                      Icons.delete_outline,
                      size: compact ? 18 : 24,
                      color: Colors.red,
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ),
        ],
      ),
    );
    if (!faded) return card;
    return Opacity(opacity: kUnavailableCategoryOpacity, child: card);
  }
}

class _EditCategoryDialog extends StatefulWidget {
  const _EditCategoryDialog({required this.category});

  final ExpenseCategory category;

  @override
  State<_EditCategoryDialog> createState() => _EditCategoryDialogState();
}

class _EditCategoryDialogState extends State<_EditCategoryDialog> {
  late final TextEditingController _controller;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.category.en);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final message = CategoryCatalog.instance.validateName(
      _controller.text,
      ignoreId: widget.category.id,
    );
    if (message != null) {
      setState(() => _error = message);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await CategoryCatalog.instance.renameCategory(
        id: widget.category.id,
        raw: _controller.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    return AlertDialog(
      title: Text(AppI18n.t(context, en: 'Edit', ar: 'تعديل')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        enabled: !_saving,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          labelText: AppI18n.t(
            context,
            en: 'Category Name',
            ar: 'اسم الفئة',
          ),
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(AppI18n.t(context, en: 'Cancel', ar: 'إلغاء')),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(AppI18n.t(context, en: 'Update', ar: 'تحديث')),
        ),
      ],
    );
  }
}
