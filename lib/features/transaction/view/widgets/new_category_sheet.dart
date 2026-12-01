import 'package:flutter/material.dart';
import 'package:know_your_expenses/features/common_widgets/common_widgets.dart';
import 'package:know_your_expenses/features/common_widgets/finance_text_field.dart';
import 'package:know_your_expenses/features/common_widgets/finance_widgets.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/category_icon.dart';
import '../../../common_widgets/finance_bottom_sheet.dart';

class NewCategorySheet extends StatefulWidget {
  final List<CategoryModel> existingCategories;
  final Future<CategoryModel?> Function(String name, String iconKey) onSave;
  final CategoryModel? initialCategory;
  const NewCategorySheet({
    super.key,
    required this.existingCategories,
    required this.onSave,
    this.initialCategory,
  });
  @override
  State<NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends State<NewCategorySheet> {
  final name = TextEditingController();
  final search = TextEditingController();
  final bodyScroll = ScrollController();
  final selectedIcon = ValueNotifier('other');
  final nameError = ValueNotifier<String?>(null);
  final saveError = ValueNotifier<String?>(null);
  final saving = ValueNotifier(false);
  @override
  void initState() {
    super.initState();
    name.text = widget.initialCategory?.name ?? '';
    selectedIcon.value = widget.initialCategory?.iconKey ?? 'other';
  }

  @override
  void dispose() {
    name.dispose();
    search.dispose();
    bodyScroll.dispose();
    selectedIcon.dispose();
    nameError.dispose();
    saveError.dispose();
    saving.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving.value) return;
    final value = name.text.trim();
    final normalized = normalizedCategoryName(value);
    final duplicate = widget.existingCategories.any(
      (category) =>
          (category.id != widget.initialCategory?.id ||
              category.groupId != widget.initialCategory?.groupId) &&
          normalizedCategoryName(category.name) == normalized,
    );
    if (normalized.isEmpty || duplicate) {
      nameError.value = duplicate
          ? 'Category already exists'
          : 'Enter a category name';
      await bodyScroll.animateTo(
        0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    saving.value = true;
    nameError.value = null;
    saveError.value = null;
    try {
      final result = await widget.onSave(value, selectedIcon.value);
      if (!mounted) return;
      if (result != null) {
        Navigator.pop(context, result);
        return;
      }
      saveError.value = 'Could not save. Please try again.';
    } on CategoryUpdateException catch (error) {
      if (mounted) saveError.value = error.message;
    } on StateError {
      if (mounted) nameError.value = 'Category already exists';
    } catch (_) {
      if (mounted) saveError.value = 'Could not save. Please try again.';
    } finally {
      if (mounted) saving.value = false;
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required String keyName,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    decoration: BoxDecoration(
      color: const Color(0xFFF3F8F5),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: nameError.value != null && controller == name
            ? FinanceColors.expense
            : FinanceColors.line,
      ),
    ),
    child: Row(
      children: [
        if (controller == search) ...[
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: FinanceColors.muted,
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: FinanceTextField(
            key: ValueKey(keyName),
            controller: controller,
            enabled: !saving.value,
            hint: hint,
            maxLength: controller == name ? 40 : null,
            padding: EdgeInsets.zero,
            onChanged: (_) {
              nameError.value = null;
              saveError.value = null;
            },
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      name,
      search,
      selectedIcon,
      nameError,
      saveError,
      saving,
    ]),
    builder: (context, _) {
      final icons = CategoryIcon.labels.entries
          .where(
            (entry) => entry.value.toLowerCase().contains(
              search.text.trim().toLowerCase(),
            ),
          )
          .toList();
      return FinanceBottomSheet(
        title: widget.initialCategory == null
            ? 'New category'
            : 'Edit category',
        subtitle: 'Choose a name and icon',
        fraction: .9,
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (saveError.value != null) ...[
              FinanceMessage(saveError.value!),
              const SizedBox(height: 10),
            ],
            if (widget.initialCategory != null) ...[
              Text(
                'Updates the name and icon on related transactions and in Stats.',
                style: financeTextStyle(11.5, color: FinanceColors.muted),
              ),
              const SizedBox(height: 10),
            ],
            elevatedButton(
              onPressed: save,
              title: widget.initialCategory == null
                  ? 'Add category'
                  : 'Save changes',
              color: FinanceColors.green,
              isLoading: saving.value,
              loadingLabel: 'Saving…',
              isShowShadow: false,
              buttonStyle: ElevatedButton.styleFrom(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ],
        ),
        child: CustomScrollView(
          controller: bodyScroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Category name',
                      style: financeTextStyle(12, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    _field(
                      controller: name,
                      hint: 'e.g. Fitness',
                      keyName: 'category-name',
                    ),
                    if (nameError.value != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          nameError.value!,
                          style: financeTextStyle(
                            12,
                            color: FinanceColors.expense,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: FinanceColors.pale,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: CategoryIcon(
                              categoryId: selectedIcon.value,
                              fallback: Icons.category,
                              size: 34,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.text.trim().isEmpty
                                      ? 'Your category'
                                      : name.text.trim(),
                                  maxLines: 2,
                                  style: financeTextStyle(
                                    15,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${CategoryIcon.labels[selectedIcon.value]} icon',
                                  maxLines: 2,
                                  style: financeTextStyle(
                                    11.5,
                                    color: FinanceColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Text(
                          'Choose an icon',
                          style: financeTextStyle(15, weight: FontWeight.w700),
                        ),
                        const Spacer(),
                        Text(
                          '${CategoryIcon.assets.length} icons',
                          style: financeTextStyle(
                            11.5,
                            color: FinanceColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _field(
                      controller: search,
                      hint: 'Search icons',
                      keyName: 'category-icon-search',
                    ),
                  ],
                ),
              ),
            ),
            if (icons.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Text(
                      'No matching icons',
                      style: financeTextStyle(13),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                sliver: SliverGrid.builder(
                  itemCount: icons.length,
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 100,
                    mainAxisExtent:
                        96 +
                        (MediaQuery.textScalerOf(context).scale(11) - 11) * 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (context, index) {
                    final icon = icons[index];
                    final selected = icon.key == selectedIcon.value;
                    return Semantics(
                      selected: selected,
                      button: true,
                      label: '${icon.value} icon',
                      child: InkWell(
                        onTap: saving.value
                            ? null
                            : () {
                                selectedIcon.value = icon.key;
                                FocusScope.of(context).unfocus();
                              },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 10, 6, 7),
                          decoration: BoxDecoration(
                            color: selected ? FinanceColors.pale : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? FinanceColors.green
                                  : FinanceColors.line,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Column(
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: CategoryIcon(
                                        categoryId: icon.key,
                                        fallback: Icons.category,
                                        size: 34,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    height:
                                        MediaQuery.textScalerOf(
                                          context,
                                        ).scale(11) *
                                        2.8,
                                    child: Center(
                                      child: Text(
                                        icon.value,
                                        textAlign: TextAlign.center,
                                        maxLines: icon.value.contains(' ')
                                            ? 2
                                            : 1,
                                        softWrap: icon.value.contains(' '),
                                        overflow: TextOverflow.ellipsis,
                                        style: financeTextStyle(
                                          11,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (selected)
                                const Positioned(
                                  top: 0,
                                  right: 0,
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    color: FinanceColors.green,
                                    size: 13,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    },
  );
}
