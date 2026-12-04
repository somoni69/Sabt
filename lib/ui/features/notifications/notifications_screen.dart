import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/ru_dates.dart';
import 'package:sabt_lite/domain/models/notification_item.dart';
import 'package:sabt_lite/ui/features/studio/studio_view_model.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Экран «Уведомления» в стиле «Профиля» — реальная лента БД Sabt с пагинацией и отметкой прочтения.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.viewModel});

  final StudioViewModel viewModel;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _scrollController = ScrollController();

  NotificationFilter _filter = NotificationFilter.all;
  List<NotificationItem> _items = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _markingAll = false;
  bool _hasMore = false;
  int _currentPage = 1;
  String? _error;
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore || _isLoading) return;
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      _loadNextPage();
    }
  }

  Future<void> _loadFirstPage() async {
    final token = ++_requestToken;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        widget.viewModel.fetchNotifications(category: _filter.apiValue),
        widget.viewModel.loadUnreadNotificationsCount(),
      ]);
      if (!mounted || token != _requestToken) return;
      final page = results[0] as NotificationsPage;
      setState(() {
        _items = page.items;
        _currentPage = page.currentPage;
        _hasMore = page.hasMore;
        _isLoading = false;
      });
    } on ApiError catch (err) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _error = err.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (_isLoadingMore || !_hasMore) return;
    final token = _requestToken;
    setState(() => _isLoadingMore = true);
    try {
      final page = await widget.viewModel.fetchNotifications(
        page: _currentPage + 1,
        category: _filter.apiValue,
      );
      if (!mounted || token != _requestToken) return;
      final existingIds = _items.map((e) => e.id).toSet();
      final appended = [
        ..._items,
        for (final item in page.items)
          if (existingIds.add(item.id)) item,
      ];
      setState(() {
        _items = appended;
        _currentPage = page.currentPage;
        _hasMore = page.hasMore;
        _isLoadingMore = false;
      });
    } on ApiError {
      if (!mounted || token != _requestToken) return;
      setState(() => _isLoadingMore = false);
    }
  }

  void _selectFilter(NotificationFilter filter) {
    if (_filter == filter) return;
    HapticFeedback.selectionClick();
    setState(() {
      _filter = filter;
      _items = const [];
    });
    _loadFirstPage();
  }

  Future<void> _onTapItem(NotificationItem item) async {
    HapticFeedback.selectionClick();
    if (!item.isRead) {
      setState(() {
        _items = [
          for (final current in _items)
            current.id == item.id ? current.markedRead() : current,
        ];
      });
      await widget.viewModel.markNotificationRead(item);
    }

    final targetDate = item.parsedAppointmentDate;
    if (targetDate != null && mounted) {
      widget.viewModel.selectDate(targetDate);
      Navigator.of(context).pop();
    }
  }

  Future<void> _markAllAsRead() async {
    if (_markingAll) return;
    HapticFeedback.selectionClick();
    setState(() {
      _markingAll = true;
      _items = [for (final item in _items) item.markedRead()];
    });
    try {
      await widget.viewModel.markAllNotificationsRead();
      if (!mounted) return;
      SabtToast.show(context, 'Все уведомления отмечены прочитанными');
    } on ApiError catch (err) {
      if (!mounted) return;
      SabtToast.show(context, err.message);
      await _loadFirstPage();
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  List<(String, List<NotificationItem>)> _groupByDay(
    List<NotificationItem> items,
  ) {
    final today = widget.viewModel.todayDate;
    final yesterday = today.subtract(const Duration(days: 1));
    final grouped = <String, List<NotificationItem>>{};
    final labels = <String, String>{};

    for (final item in items) {
      final date = RuDates.dateOnly(item.createdAt);
      final key = RuDates.key(date);
      grouped.putIfAbsent(key, () => []).add(item);
      labels.putIfAbsent(key, () {
        if (RuDates.isSameDay(date, today)) return 'Сегодня';
        if (RuDates.isSameDay(date, yesterday)) return 'Вчера';
        return RuDates.dayMonth(date);
      });
    }

    return [for (final e in grouped.entries) (labels[e.key]!, e.value)];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final counts = widget.viewModel.unreadNotificationsByCategory;
        final hasUnread =
            widget.viewModel.unreadNotificationsCount > 0 ||
            _items.any((n) => !n.isRead);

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
              'Уведомления',
              style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
            ),
            actions: [
              if (hasUnread)
                Padding(
                  padding: const EdgeInsets.only(right: SabtSpace.m),
                  child: Center(
                    child: SabtIconButton(
                      tooltip: 'Прочитать все',
                      icon: AppIcons.markAllRead,
                      color: c.primary,
                      backgroundColor: c.primaryTint,
                      borderColor: c.primaryTintStrong,
                      onPressed: _markingAll ? null : _markAllAsRead,
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: SabtSpace.screen,
                  ),
                  itemCount: NotificationFilter.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final item = NotificationFilter.values[index];
                    final count = counts[item.countKey] ?? 0;
                    return SabtChip(
                      label: item.label,
                      count: count > 0 ? count : null,
                      selected: _filter == item,
                      onTap: () => _selectFilter(item),
                    );
                  },
                ),
              ),
              const SizedBox(height: SabtSpace.s),
              Expanded(
                child: RefreshIndicator(
                  color: c.primary,
                  onRefresh: _loadFirstPage,
                  child: _buildBody(c),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(SabtColors c) {
    if (_isLoading && _items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.s,
          SabtSpace.screen,
          SabtSpace.xxl,
        ),
        children: const [_NotificationsSkeleton()],
      );
    }

    if (_error != null && _items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.m,
          SabtSpace.screen,
          SabtSpace.xxl,
        ),
        children: [
          _EmptyStateCard(
            icon: AppIcons.warning,
            tone: SabtIconTone.crimson,
            title: 'Не удалось загрузить уведомления',
            subtitle: _error!,
            actionLabel: 'Повторить',
            onAction: _loadFirstPage,
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.m,
          SabtSpace.screen,
          SabtSpace.xxl,
        ),
        children: const [
          _EmptyStateCard(
            icon: AppIcons.notificationActive,
            tone: SabtIconTone.violet,
            title: 'Уведомлений нет',
            subtitle: 'Здесь появятся новые записи, отмены и важные события.',
          ),
        ],
      );
    }

    final groups = _groupByDay(_items);

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        SabtSpace.screen,
        SabtSpace.s,
        SabtSpace.screen,
        SabtSpace.xxl + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: groups.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, groupIndex) {
        if (groupIndex == groups.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: SabtSpace.l),
            child: Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: c.primary,
                ),
              ),
            ),
          );
        }

        final (dayLabel, groupItems) = groups[groupIndex];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (groupIndex > 0) const SizedBox(height: SabtSpace.l),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                header: true,
                child: Text(
                  dayLabel.toUpperCase(),
                  style: SabtText.captionStrong.copyWith(
                    color: c.textTertiary,
                    letterSpacing: 0.48,
                  ),
                ),
              ),
            ),
            for (var i = 0; i < groupItems.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _NotificationCard(
                item: groupItems[i],
                onTap: () => _onTapItem(groupItems[i]),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  (IconData, SabtIconTone) _visual() {
    final kind = item.resolvedKind.toLowerCase();
    if (kind.contains('cancel') || kind.contains('no_show')) {
      return (AppIcons.calendarRemove, SabtIconTone.crimson);
    }
    if (item.category == 'analytics' || kind.contains('summary')) {
      return (AppIcons.chart, SabtIconTone.amber);
    }
    if (item.category == 'records' ||
        kind.contains('appointment') ||
        kind.contains('booked')) {
      return (AppIcons.calendarCheck, SabtIconTone.violet);
    }
    return (AppIcons.notificationActive, SabtIconTone.slate);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (icon, iconTone) = _visual();
    final unread = !item.isRead;
    final radius = BorderRadius.circular(SabtRadius.card);
    final timeStr =
        '${item.createdAt.hour.toString().padLeft(2, '0')}:'
        '${item.createdAt.minute.toString().padLeft(2, '0')}';

    final title = item.title.isNotEmpty ? item.title : 'Уведомление';

    return Container(
      decoration: BoxDecoration(
        color: unread ? c.primaryTint.withValues(alpha: 0.42) : c.surface,
        borderRadius: radius,
        border: Border.all(color: unread ? c.primaryTintStrong : c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SabtIconBadge(icon: icon, tone: iconTone, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: SabtText.calloutStrong.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeStr,
                            style: SabtText.caption.copyWith(
                              color: c.textTertiary,
                              fontFeatures: SabtText.tabular,
                            ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: c.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (item.message.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.message,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: SabtText.footnote.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                      if (item.parsedAppointmentDate != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Открыть в расписании',
                              style: SabtText.captionStrong.copyWith(
                                color: c.primaryText,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              AppIcons.chevronRight,
                              size: 13,
                              color: c.primaryText,
                            ),
                          ],
                        ),
                      ],
                    ],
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

class _NotificationsSkeleton extends StatelessWidget {
  const _NotificationsSkeleton();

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
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(40, 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(150, 15),
                      const SizedBox(height: 8),
                      bar(210, 12),
                      const SizedBox(height: 6),
                      bar(120, 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final SabtIconTone tone;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          SabtIconBadge(icon: icon, tone: tone, size: 52),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: SabtText.bodyStrong.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 4),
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
