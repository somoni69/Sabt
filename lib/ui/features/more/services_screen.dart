import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/formatters.dart';
import 'package:sabt_lite/domain/models/studio_models.dart';
import 'package:sabt_lite/ui/features/studio/studio_view_model.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

enum _ServiceEditorResult { created, updated, deleted }

/// Экран «Услуги и цены» в стиле экрана «Профиль» (живые данные из БД Sabt).
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key, required this.viewModel});

  final StudioViewModel viewModel;

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  String? _busyServiceId;
  String? _actionError;

  Future<void> _toggleService(String id) async {
    if (_busyServiceId != null) return;
    setState(() {
      _busyServiceId = id;
      _actionError = null;
    });
    try {
      await widget.viewModel.toggleServiceActive(id);
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() => _actionError = err.message);
    } finally {
      if (mounted) setState(() => _busyServiceId = null);
    }
  }

  Future<void> _openServiceEditor({ServiceItem? service}) async {
    final result = await showSabtSheet<_ServiceEditorResult>(
      context,
      builder: (_) =>
          _ServiceEditorSheet(viewModel: widget.viewModel, service: service),
    );
    if (!mounted || result == null) return;
    final message = switch (result) {
      _ServiceEditorResult.created => 'Услуга добавлена',
      _ServiceEditorResult.updated => 'Услуга сохранена',
      _ServiceEditorResult.deleted => 'Услуга удалена',
    };
    SabtToast.show(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final services = vm.services;

        return Scaffold(
          backgroundColor: c.bg,
          appBar: AppBar(
            backgroundColor: c.bg,
            automaticallyImplyLeading: false,
            leadingWidth: 64,
            leading: Padding(
              padding: const EdgeInsets.only(left: SabtSpace.m),
              child: Center(
                child: SabtIconButton(
                  tooltip: 'Назад',
                  icon: AppIcons.chevronLeft,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            title: Text(
              'Услуги и цены',
              style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
            ),
            actions: [
              if (vm.canManageCompany)
                Padding(
                  padding: const EdgeInsets.only(right: SabtSpace.m),
                  child: Center(
                    child: SabtIconButton(
                      tooltip: 'Добавить услугу',
                      icon: AppIcons.plus,
                      color: c.primary,
                      backgroundColor: c.primaryTint,
                      borderColor: c.primaryTintStrong,
                      onPressed: _openServiceEditor,
                    ),
                  ),
                ),
            ],
          ),
          body: RefreshIndicator(
            color: c.primary,
            onRefresh: vm.loadServices,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                SabtSpace.screen,
                SabtSpace.m,
                SabtSpace.screen,
                SabtSpace.xxl + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _ServicesSummaryCard(
                  activeCount: vm.activeServicesCount,
                  totalCount: services.length,
                  isLoading: vm.isLoadingServices && services.isEmpty,
                  canManage: vm.canManageCompany,
                ),
                if (vm.canManageCompany) ...[
                  const SizedBox(height: SabtSpace.l),
                  SabtButton(
                    label: 'Добавить услугу',
                    icon: AppIcons.plus,
                    expand: true,
                    onPressed: _openServiceEditor,
                  ),
                ],
                if (_actionError != null) ...[
                  const SizedBox(height: SabtSpace.m),
                  Text(
                    _actionError!,
                    style: SabtText.footnoteMedium.copyWith(color: c.danger),
                  ),
                ],
                const SizedBox(height: SabtSpace.xl),
                if (vm.isLoadingServices && services.isEmpty)
                  const _ServicesSkeleton()
                else if (vm.servicesError != null && services.isEmpty)
                  _StateCard(
                    title: 'Не удалось загрузить услуги',
                    subtitle: vm.servicesError!,
                    actionLabel: 'Повторить',
                    onAction: vm.loadServices,
                  )
                else if (services.isEmpty)
                  _StateCard(
                    title: 'Услуг пока нет',
                    subtitle: vm.canManageCompany
                        ? 'Добавьте первую услугу, чтобы клиенты и мастера могли выбирать её при записи.'
                        : 'Администратор пока не добавил услуги в каталог.',
                    actionLabel: vm.canManageCompany ? 'Добавить услугу' : null,
                    onAction: vm.canManageCompany ? _openServiceEditor : null,
                  )
                else ...[
                  Text(
                    'КАТАЛОГ · ${services.length}',
                    style: SabtText.captionStrong.copyWith(
                      color: c.textTertiary,
                      letterSpacing: 0.48,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < services.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _ServiceCard(
                      service: services[i],
                      canManage: vm.canManageCompany,
                      isBusy: _busyServiceId == services[i].id,
                      onTap: vm.canManageCompany
                          ? () => _openServiceEditor(service: services[i])
                          : null,
                      onToggle: () => _toggleService(services[i].id),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ServicesSummaryCard extends StatelessWidget {
  const _ServicesSummaryCard({
    required this.activeCount,
    required this.totalCount,
    required this.isLoading,
    required this.canManage,
  });

  final int activeCount;
  final int totalCount;
  final bool isLoading;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final subtitle = canManage
        ? (totalCount > 0
              ? 'Нажмите на услугу, чтобы изменить или удалить'
              : 'Управление каталогом и ценами')
        : 'Просмотр каталога компании';

    return Container(
      padding: const EdgeInsets.all(SabtSpace.l),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          const SabtIconBadge(
            icon: AppIcons.shop,
            tone: SabtIconTone.violet,
            size: 50,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLoading
                      ? 'Загрузка…'
                      : 'Активно $activeCount из $totalCount',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.sheetTitle.copyWith(
                    color: c.textPrimary,
                    fontFeatures: SabtText.tabular,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.footnote.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.canManage,
    required this.isBusy,
    required this.onTap,
    required this.onToggle,
  });

  final ServiceItem service;
  final bool canManage;
  final bool isBusy;
  final VoidCallback? onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.card);
    final description = service.description?.trim() ?? '';

    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.calloutStrong.copyWith(
                    color: service.active ? c.textPrimary : c.textTertiary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      formatTjs(service.priceTjs),
                      style: SabtText.footnoteStrong.copyWith(
                        color: service.active ? c.primaryText : c.textTertiary,
                        fontFeatures: SabtText.tabular,
                      ),
                    ),
                    Text(
                      ' · ${service.durationMinutes} мин',
                      style: SabtText.footnote.copyWith(
                        color: c.textTertiary,
                        fontFeatures: SabtText.tabular,
                      ),
                    ),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SabtText.caption.copyWith(color: c.textTertiary),
                  ),
                ],
              ],
            ),
          ),
          if (canManage) ...[
            const SizedBox(width: 12),
            if (isBusy)
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.primary,
                ),
              )
            else
              SabtSwitch(
                value: service.active,
                semanticLabel: 'Включить услугу ${service.name}',
                onChanged: (_) => onToggle(),
              ),
          ],
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: radius,
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: onTap == null
            ? body
            : InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
                borderRadius: radius,
                child: body,
              ),
      ),
    );
  }
}

class _ServiceEditorSheet extends StatefulWidget {
  const _ServiceEditorSheet({required this.viewModel, this.service});

  final StudioViewModel viewModel;
  final ServiceItem? service;

  @override
  State<_ServiceEditorSheet> createState() => _ServiceEditorSheetState();
}

class _ServiceEditorSheetState extends State<_ServiceEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;
  late final TextEditingController _descriptionController;

  late bool _isActive;
  bool _confirmingDelete = false;
  bool _saving = false;
  String? _nameError;
  String? _submitError;

  bool get _isEditing => widget.service != null;

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    _nameController = TextEditingController(text: s?.name ?? '');
    _priceController = TextEditingController(
      text: s != null ? '${s.priceTjs}' : '100',
    );
    _durationController = TextEditingController(
      text: s != null ? '${s.durationMinutes}' : '45',
    );
    _descriptionController = TextEditingController(text: s?.description ?? '');
    _isActive = s?.active ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Введите название услуги');
      return;
    }

    final price = int.tryParse(_priceController.text.trim()) ?? 0;
    final duration = int.tryParse(_durationController.text.trim()) ?? 30;
    final description = _descriptionController.text.trim();

    setState(() {
      _saving = true;
      _nameError = null;
      _submitError = null;
    });

    try {
      final existing = widget.service;
      if (existing == null) {
        await widget.viewModel.addService(
          name: name,
          priceTjs: price,
          durationMinutes: duration,
          description: description,
        );
        if (!mounted) return;
        Navigator.of(context).pop(_ServiceEditorResult.created);
      } else {
        await widget.viewModel.updateService(
          service: existing,
          name: name,
          priceTjs: price,
          durationMinutes: duration,
          isActive: _isActive,
          description: description,
        );
        if (!mounted) return;
        Navigator.of(context).pop(_ServiceEditorResult.updated);
      }
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _submitError = err.message;
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.service;
    if (existing == null || _saving) return;
    setState(() {
      _saving = true;
      _submitError = null;
    });
    try {
      await widget.viewModel.deleteService(existing.id);
      if (!mounted) return;
      Navigator.of(context).pop(_ServiceEditorResult.deleted);
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _confirmingDelete = false;
        _submitError = err.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final Widget footer;
    if (_confirmingDelete && _isEditing) {
      footer = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Удалить «${widget.service!.name}» из каталога?',
            textAlign: TextAlign.center,
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SabtButton(
                  label: 'Отмена',
                  variant: SabtButtonVariant.secondary,
                  onPressed: _saving
                      ? null
                      : () => setState(() => _confirmingDelete = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SabtButton(
                  label: 'Удалить',
                  variant: SabtButtonVariant.danger,
                  loading: _saving,
                  onPressed: _delete,
                ),
              ),
            ],
          ),
        ],
      );
    } else if (_isEditing) {
      footer = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SabtButton(
            label: 'Сохранить',
            expand: true,
            loading: _saving,
            onPressed: _submit,
          ),
          const SizedBox(height: 8),
          SabtButton(
            label: 'Удалить услугу',
            variant: SabtButtonVariant.dangerTint,
            expand: true,
            onPressed: _saving
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() => _confirmingDelete = true);
                  },
          ),
        ],
      );
    } else {
      footer = SabtButton(
        label: 'Добавить в каталог',
        expand: true,
        loading: _saving,
        onPressed: _submit,
      );
    }

    return SabtSheet(
      title: _isEditing ? 'Редактировать услугу' : 'Новая услуга',
      footer: footer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Название',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            autofocus: !_isEditing,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: 'Название услуги',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: SabtSpace.m),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Цена (TJS)',
                      style: SabtText.footnoteMedium.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: SabtText.input.copyWith(
                        color: c.textPrimary,
                        fontFeatures: SabtText.tabular,
                      ),
                      decoration: const InputDecoration(hintText: '100'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Длительность (мин)',
                      style: SabtText.footnoteMedium.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: SabtText.input.copyWith(
                        color: c.textPrimary,
                        fontFeatures: SabtText.tabular,
                      ),
                      decoration: const InputDecoration(hintText: '45'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SabtSpace.m),
          Text(
            'Описание (необязательно)',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _descriptionController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            maxLines: 2,
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Коротко об услуге для клиентов',
            ),
          ),
          if (_isEditing) ...[
            const SizedBox(height: SabtSpace.m),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(SabtRadius.button),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Активна в каталоге',
                          style: SabtText.calloutStrong.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isActive
                              ? 'Доступна для выбора при записи'
                              : 'Скрыта из каталога записей',
                          style: SabtText.caption.copyWith(
                            color: c.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SabtSwitch(
                    value: _isActive,
                    semanticLabel: 'Активна в каталоге',
                    onChanged: (next) => setState(() => _isActive = next),
                  ),
                ],
              ),
            ),
          ],
          if (_submitError != null) ...[
            const SizedBox(height: SabtSpace.m),
            Text(
              _submitError!,
              style: SabtText.footnoteMedium.copyWith(color: c.danger),
            ),
          ],
        ],
      ),
    );
  }
}

class _ServicesSkeleton extends StatelessWidget {
  const _ServicesSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
      ),
    );

    return Column(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(140, 15),
                      const SizedBox(height: 8),
                      bar(92, 12),
                    ],
                  ),
                ),
                bar(46, 26),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: SabtText.bodyStrong.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: SabtText.footnote.copyWith(color: c.textTertiary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            SabtButton(
              label: actionLabel!,
              variant: SabtButtonVariant.tint,
              size: SabtButtonSize.small,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
