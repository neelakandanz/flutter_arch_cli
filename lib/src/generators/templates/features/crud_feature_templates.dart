import '../../../models/project_config.dart';

/// Generates an end-to-end CRUD reference module (`features/items/`).
///
/// It wires model → repository → controller → view for list, search,
/// pagination, detail, create/edit, and delete. Copy the folder, rename
/// `Item`, and swap the repository body for real API calls.
class CrudFeatureTemplates {
  const CrudFeatureTemplates._();

  static const _dir = 'lib/features/items';

  static Map<String, String> generate(ProjectConfig config) {
    return {
      '$_dir/models/item_model.dart': _model(),
      '$_dir/repositories/item_repository.dart': _repository(),
      '$_dir/bindings/item_list_binding.dart': _listBinding(),
      '$_dir/bindings/item_detail_binding.dart': _detailBinding(),
      '$_dir/bindings/item_form_binding.dart': _formBinding(),
      '$_dir/controllers/item_list_controller.dart': _listController(),
      '$_dir/controllers/item_detail_controller.dart': _detailController(),
      '$_dir/controllers/item_form_controller.dart': _formController(),
      '$_dir/views/item_list_view.dart': _listView(),
      '$_dir/views/item_detail_view.dart': _detailView(),
      '$_dir/views/item_form_view.dart': _formView(),
      '$_dir/widgets/item_card.dart': _itemCard(),
    };
  }

  static String _model() => '''
import '../../../data/models/base_model.dart';

/// Reference domain model for the CRUD module.
class ItemModel extends BaseModel {
  const ItemModel({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    this.isActive = true,
  });

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    return ItemModel(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  final String id;
  final String title;
  final String description;
  final DateTime createdAt;
  final bool isActive;

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive,
    };
  }

  ItemModel copyWith({
    String? title,
    String? description,
    bool? isActive,
  }) {
    return ItemModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}
''';

  static String _repository() => '''
import '../models/item_model.dart';

/// Data access for the CRUD module.
///
/// The body is an in-memory fake so the generated app runs immediately.
/// Replace each method with a call through `ApiClient` — the signatures are
/// already the shape the controllers expect.
///
/// Deliberately a plain class rather than a `GetxService`: it has no
/// lifecycle, and staying plain keeps it trivial to mock in tests.
class ItemRepository {
  final List<ItemModel> _store = List.generate(
    47,
    (index) => ItemModel(
      id: '\${index + 1}',
      title: 'Item \${index + 1}',
      description: 'Description for item \${index + 1}.',
      createdAt: DateTime.now().subtract(Duration(days: index)),
      isActive: index % 4 != 0,
    ),
  );

  /// Returns one page of items, optionally filtered by [query].
  Future<List<ItemModel>> fetchPage({
    required int page,
    required int pageSize,
    String query = '',
  }) async {
    // TODO: Replace with
    //   Get.find<ApiClient>().get(ApiEndpoints.items, queryParameters: {...})
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final filtered = query.isEmpty
        ? _store
        : _store
            .where(
              (item) =>
                  item.title.toLowerCase().contains(query.toLowerCase()) ||
                  item.description.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();

    final start = (page - 1) * pageSize;
    if (start >= filtered.length) return const [];
    final end = (start + pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  Future<ItemModel?> fetchById(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final index = _store.indexWhere((item) => item.id == id);
    return index == -1 ? null : _store[index];
  }

  Future<ItemModel> create(ItemModel item) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final created = ItemModel(
      id: '\${_store.length + 1}',
      title: item.title,
      description: item.description,
      createdAt: DateTime.now(),
      isActive: item.isActive,
    );
    _store.insert(0, created);
    return created;
  }

  Future<ItemModel> update(ItemModel item) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final index = _store.indexWhere((element) => element.id == item.id);
    if (index != -1) _store[index] = item;
    return item;
  }

  Future<void> delete(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _store.removeWhere((item) => item.id == id);
  }
}
''';

  static String _listBinding() => '''
import 'package:get/get.dart';

import '../controllers/item_list_controller.dart';
import '../repositories/item_repository.dart';

class ItemListBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ItemRepository>(ItemRepository.new, fenix: true);
    Get.lazyPut<ItemListController>(ItemListController.new);
  }
}
''';

  static String _detailBinding() => '''
import 'package:get/get.dart';

import '../controllers/item_detail_controller.dart';
import '../repositories/item_repository.dart';

class ItemDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ItemRepository>(ItemRepository.new, fenix: true);
    Get.lazyPut<ItemDetailController>(ItemDetailController.new);
  }
}
''';

  static String _formBinding() => '''
import 'package:get/get.dart';

import '../controllers/item_form_controller.dart';
import '../repositories/item_repository.dart';

class ItemFormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ItemRepository>(ItemRepository.new, fenix: true);
    Get.lazyPut<ItemFormController>(ItemFormController.new);
  }
}
''';

  static String _listController() => '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/debouncer.dart';
import '../../../shared/dialogs/confirm_dialog.dart';
import '../models/item_model.dart';
import '../repositories/item_repository.dart';

/// List screen with search, infinite-scroll pagination, and delete.
class ItemListController extends GetxController {
  ItemRepository get _repository => Get.find<ItemRepository>();

  final searchController = TextEditingController();
  final scrollController = ScrollController();
  final _debouncer = Debouncer();

  final _items = <ItemModel>[].obs;
  List<ItemModel> get items => _items;

  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  final _isLoadingMore = false.obs;
  bool get isLoadingMore => _isLoadingMore.value;

  final _hasMore = true.obs;
  bool get hasMore => _hasMore.value;

  final _query = ''.obs;
  String get query => _query.value;

  int _page = 1;

  @override
  void onInit() {
    super.onInit();
    scrollController.addListener(_onScroll);
    refreshItems();
  }

  void onSearchChanged(String value) {
    _debouncer(() {
      _query.value = value.trim();
      refreshItems();
    });
  }

  void clearSearch() {
    searchController.clear();
    _query.value = '';
    refreshItems();
  }

  Future<void> refreshItems() async {
    _page = 1;
    _hasMore.value = true;
    _isLoading.value = true;
    try {
      final page = await _repository.fetchPage(
        page: _page,
        pageSize: AppConstants.paginationLimit,
        query: query,
      );
      _items.assignAll(page);
      _hasMore.value = page.length == AppConstants.paginationLimit;
    } catch (error) {
      Get.snackbar(
        'Could not load items',
        '\$error',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore.value || !_hasMore.value || _isLoading.value) return;

    _isLoadingMore.value = true;
    try {
      final next = await _repository.fetchPage(
        page: _page + 1,
        pageSize: AppConstants.paginationLimit,
        query: query,
      );
      if (next.isEmpty) {
        _hasMore.value = false;
      } else {
        _page++;
        _items.addAll(next);
        _hasMore.value = next.length == AppConstants.paginationLimit;
      }
    } finally {
      _isLoadingMore.value = false;
    }
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final threshold = scrollController.position.maxScrollExtent - 200;
    if (scrollController.position.pixels >= threshold) {
      loadMore();
    }
  }

  Future<void> openDetail(ItemModel item) async {
    await Get.toNamed<void>(AppRoutes.itemDetail, arguments: item.id);
    await refreshItems();
  }

  Future<void> openCreateForm() async {
    await Get.toNamed<void>(AppRoutes.itemForm);
    await refreshItems();
  }

  Future<void> deleteItem(ItemModel item) async {
    final confirmed = await ConfirmDialog.show(
      context: Get.context!,
      title: 'Delete item',
      message: 'Delete "\${item.title}"? This cannot be undone.',
      confirmText: 'Delete',
      isDanger: true,
    );
    if (!confirmed) return;

    try {
      await _repository.delete(item.id);
      _items.removeWhere((element) => element.id == item.id);
      Get.snackbar(
        'Deleted',
        '\${item.title} was removed.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (error) {
      Get.snackbar(
        'Delete failed',
        '\$error',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  void onClose() {
    scrollController
      ..removeListener(_onScroll)
      ..dispose();
    searchController.dispose();
    _debouncer.dispose();
    super.onClose();
  }
}
''';

  static String _detailController() => '''
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../models/item_model.dart';
import '../repositories/item_repository.dart';

class ItemDetailController extends GetxController {
  ItemRepository get _repository => Get.find<ItemRepository>();

  final _item = Rxn<ItemModel>();
  ItemModel? get item => _item.value;

  final _isLoading = true.obs;
  bool get isLoading => _isLoading.value;

  /// Item id passed via `Get.toNamed(AppRoutes.itemDetail, arguments: id)`.
  String get itemId => Get.arguments as String? ?? '';

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    _isLoading.value = true;
    try {
      _item.value = await _repository.fetchById(itemId);
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> edit() async {
    final current = item;
    if (current == null) return;
    await Get.toNamed<void>(AppRoutes.itemForm, arguments: current);
    await load();
  }
}
''';

  static String _formController() => '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/item_model.dart';
import '../repositories/item_repository.dart';

/// Handles both create and edit.
///
/// Passing an [ItemModel] as the route argument switches it into edit mode.
class ItemFormController extends GetxController {
  ItemRepository get _repository => Get.find<ItemRepository>();

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final _isSaving = false.obs;
  bool get isSaving => _isSaving.value;

  final _isActive = true.obs;
  bool get isActive => _isActive.value;

  ItemModel? _existing;
  bool get isEditing => _existing != null;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (argument is ItemModel) {
      _existing = argument;
      titleController.text = argument.title;
      descriptionController.text = argument.description;
      _isActive.value = argument.isActive;
    }
  }

  void setActive(bool value) => _isActive.value = value;

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;

    _isSaving.value = true;
    try {
      final existing = _existing;
      if (existing != null) {
        await _repository.update(
          existing.copyWith(
            title: titleController.text.trim(),
            description: descriptionController.text.trim(),
            isActive: isActive,
          ),
        );
      } else {
        await _repository.create(
          ItemModel(
            id: '',
            title: titleController.text.trim(),
            description: descriptionController.text.trim(),
            createdAt: DateTime.now(),
            isActive: isActive,
          ),
        );
      }
      Get.back<void>();
      Get.snackbar(
        'Saved',
        isEditing ? 'Item updated.' : 'Item created.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (error) {
      Get.snackbar(
        'Save failed',
        '\$error',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isSaving.value = false;
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    descriptionController.dispose();
    super.onClose();
  }
}
''';

  static String _listView() => '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/item_list_controller.dart';
import '../widgets/item_card.dart';

class ItemListView extends GetView<ItemListController> {
  const ItemListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Items')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: controller.openCreateForm,
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppDimensions.spacingLg),
            child: Obx(
              () => AppTextField(
                controller: controller.searchController,
                hint: 'Search items',
                prefixIcon: Icons.search,
                onChanged: controller.onSearchChanged,
                suffixIcon: controller.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: controller.clearSearch,
                      ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refreshItems,
              child: Obx(() {
                if (controller.isLoading && controller.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (controller.items.isEmpty) {
                  return const _EmptyItems();
                }
                return ListView.builder(
                  controller: controller.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(
                    left: AppDimensions.spacingLg,
                    right: AppDimensions.spacingLg,
                    bottom: 96,
                  ),
                  itemCount: controller.items.length +
                      (controller.isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= controller.items.length) {
                      return const Padding(
                        padding: EdgeInsets.all(AppDimensions.spacingLg),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final item = controller.items[index];
                    return ItemCard(
                      item: item,
                      onTap: () => controller.openDetail(item),
                      onDelete: () => controller.deleteItem(item),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyItems extends StatelessWidget {
  const _EmptyItems();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(
          Icons.inbox_outlined,
          size: 64,
          color: Theme.of(context).disabledColor,
        ),
        const SizedBox(height: AppDimensions.spacingLg),
        Center(
          child: Text(
            'No items found',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}
''';

  static String _detailView() => '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../core/extensions/datetime_extensions.dart';
import '../controllers/item_detail_controller.dart';

class ItemDetailView extends GetView<ItemDetailController> {
  const ItemDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: controller.edit,
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final item = controller.item;
        if (item == null) {
          return const Center(child: Text('Item not found'));
        }

        return ListView(
          padding: const EdgeInsets.all(AppDimensions.spacingXl),
          children: [
            Text(
              item.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            Chip(
              label: Text(item.isActive ? 'Active' : 'Inactive'),
              backgroundColor: (item.isActive ? Colors.green : Colors.grey)
                  .withValues(alpha: 0.12),
            ),
            const SizedBox(height: AppDimensions.spacingXl),
            Text('Description', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppDimensions.spacingXs),
            Text(item.description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppDimensions.spacingXl),
            Text('Created', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppDimensions.spacingXs),
            Text(
              '\${item.createdAt.format()} · \${item.createdAt.timeAgo}',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        );
      }),
    );
  }
}
''';

  static String _formView() => '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../core/validators/form_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/item_form_controller.dart';

class ItemFormView extends GetView<ItemFormController> {
  const ItemFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(controller.isEditing ? 'Edit item' : 'New item'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.spacingXl),
          child: Form(
            key: controller.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: controller.titleController,
                  label: 'Title',
                  hint: 'Enter a title',
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) =>
                      FormValidators.required(value, 'Title'),
                ),
                const SizedBox(height: AppDimensions.spacingLg),
                AppTextField(
                  controller: controller.descriptionController,
                  label: 'Description',
                  hint: 'Enter a description',
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) =>
                      FormValidators.required(value, 'Description'),
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                Obx(
                  () => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active'),
                    value: controller.isActive,
                    onChanged: controller.setActive,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXl),
                Obx(
                  () => AppButton(
                    text: controller.isEditing ? 'Save Changes' : 'Create Item',
                    onPressed: controller.save,
                    isLoading: controller.isSaving,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
''';

  static String _itemCard() => '''
import 'package:flutter/material.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../core/extensions/datetime_extensions.dart';
import '../models/item_model.dart';

class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final ItemModel item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingMd),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacingLg,
          vertical: AppDimensions.spacingSm,
        ),
        leading: CircleAvatar(
          backgroundColor: (item.isActive ? Colors.green : Colors.grey)
              .withValues(alpha: 0.12),
          child: Icon(
            item.isActive ? Icons.check : Icons.pause,
            color: item.isActive ? Colors.green : Colors.grey,
          ),
        ),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '\${item.description}\\n\${item.createdAt.timeAgo}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
        isThreeLine: true,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          color: theme.colorScheme.error,
          onPressed: onDelete,
        ),
        onTap: onTap,
      ),
    );
  }
}
''';
}
