import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/route_activity_observer.dart';
import 'package:sabt/app/theme/app_theme.dart';
import 'package:sabt/core/notifications/push_notification_service.dart';
import 'package:sabt/core/storage/welcome_storage.dart';
import 'package:sabt/data/repositories/studio_api_repository.dart';
import 'package:sabt/domain/models/appointment.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/auth/ui/login_screen.dart';
import 'package:sabt/ui/features/auth/ui/register_screen.dart';
import 'package:sabt/ui/features/auth/ui/welcome_screen.dart';
import 'package:sabt/ui/features/more/more_screen.dart';
import 'package:sabt/ui/features/notifications/notifications_screen.dart';
import 'package:sabt/ui/features/schedule/schedule_screen.dart';
import 'package:sabt/ui/features/schedule/widgets/booking_sheet.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Корневой виджет `Sabt` с авторизацией Sabt API и светлой темой.
class SabtApp extends StatefulWidget {
  const SabtApp({
    super.key,
    this.viewModel,
    this.authController,
    this.localeController,
    this.pushService,
  });

  final StudioViewModel? viewModel;
  final AuthController? authController;
  final LocaleController? localeController;
  final PushNotificationService? pushService;

  @override
  State<SabtApp> createState() => _SabtAppState();
}

class _SabtAppState extends State<SabtApp> {
  static const _authCurve = Cubic(0.23, 1, 0.32, 1);

  late final StudioViewModel _viewModel;
  late final AuthController _authController;
  late final LocaleController _localeController;
  PushNotificationService? _pushService;
  late final bool _ownsViewModel;
  late final bool _ownsAuthController;
  late final bool _ownsLocaleController;
  late final bool _ownsPushService;
  late AuthStatus _lastAuthStatus;
  final _routeActivity = RouteActivityObserver();
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _pendingPush = ValueNotifier<PushNotificationPayload?>(null);
  bool _animateLoginFromLaunch = false;
  bool? _showWelcome;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _ownsAuthController = widget.authController == null;
    _ownsLocaleController = widget.localeController == null;
    _authController =
        widget.authController ??
        AuthController(readDeviceToken: () => _pushService?.currentToken);
    _localeController = widget.localeController ?? LocaleController();
    _lastAuthStatus = _authController.status;
    if (_lastAuthStatus == AuthStatus.authenticated) _showWelcome = false;
    _viewModel =
        widget.viewModel ??
        StudioViewModel(
          repository: StudioApiRepository(dio: _authController.dio),
        );

    _ownsPushService = widget.pushService == null && _ownsAuthController;
    _pushService =
        widget.pushService ??
        (_ownsPushService
            ? PushNotificationService(dio: _authController.dio)
            : null);
    _pushService?.onForegroundMessage = _handleForegroundPush;
    _pushService?.onNotificationOpened = _handleOpenedPush;

    _authController.addListener(_onAuthChanged);
    _viewModel.bindUser(_authController.user);

    unawaited(_loadWelcome());
    if (_ownsLocaleController) {
      unawaited(_localeController.load());
    }
    unawaited(_pushService?.initialize());
    if (_authController.status == AuthStatus.initializing) {
      unawaited(_authController.initialize());
    } else if (_authController.status == AuthStatus.authenticated) {
      _syncPushForCurrentUser();
    }
  }

  void _syncPushForCurrentUser() {
    final userId = _authController.user?.id;
    if (userId != null && userId.isNotEmpty) {
      unawaited(_pushService?.syncForUser(userId));
    }
  }

  void _handleForegroundPush(PushNotificationPayload payload) {
    if (!mounted || _authController.status != AuthStatus.authenticated) return;
    unawaited(_viewModel.loadUnreadNotificationsCount());
    unawaited(_viewModel.prefetchNotifications());
  }

  void _handleOpenedPush(PushNotificationPayload payload) {
    if (!mounted) return;
    _pendingPush.value = payload;
  }

  Future<void> _loadWelcome() async {
    final firstVisit = await WelcomeStorage.shouldShow();
    if (!mounted) return;
    // Сессия могла восстановиться раньше, чем прочитали флаг.
    if (_showWelcome == false) {
      if (firstVisit) unawaited(WelcomeStorage.markSeen());
      return;
    }
    setState(() => _showWelcome = firstVisit);
  }

  void _skipWelcome() {
    if (_showWelcome == true) unawaited(WelcomeStorage.markSeen());
    _showWelcome = false;
  }

  void _continueFromWelcome(BuildContext context, {required bool register}) {
    if (_showWelcome != true) return;
    setState(() {
      _skipWelcome();
      _animateLoginFromLaunch = false;
    });
    if (register) {
      // Как и при регистрации с экрана входа, «Назад» возвращает к логину.
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RegisterScreen(authController: _authController),
        ),
      );
    }
  }

  void _onAuthChanged() {
    final next = _authController.status;
    if (next != _lastAuthStatus) {
      if (next == AuthStatus.authenticated) {
        _skipWelcome();
        _syncPushForCurrentUser();
      } else if (next == AuthStatus.unauthenticated) {
        _pendingPush.value = null;
        unawaited(_pushService?.clearSession());
      }
      _animateLoginFromLaunch =
          _lastAuthStatus == AuthStatus.initializing &&
          next == AuthStatus.unauthenticated;
      _lastAuthStatus = next;
    } else if (next == AuthStatus.authenticated) {
      _syncPushForCurrentUser();
    }
    _viewModel.bindUser(_authController.user);
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    if (_ownsPushService) {
      unawaited(_pushService?.dispose());
    } else {
      _pushService?.onForegroundMessage = null;
      _pushService?.onNotificationOpened = null;
    }
    _pendingPush.dispose();
    if (_ownsViewModel) _viewModel.dispose();
    if (_ownsAuthController) _authController.dispose();
    if (_ownsLocaleController) _localeController.dispose();
    _routeActivity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SabtLocaleScope(
      controller: _localeController,
      child: ListenableBuilder(
        listenable: _localeController,
        builder: (context, _) => MaterialApp(
          title: 'Sabt',
          navigatorKey: _navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          themeMode: ThemeMode.light,
          locale: _localeController.locale,
          supportedLocales: const [Locale('ru'), Locale('tg')],
          navigatorObservers: [_routeActivity],
          localizationsDelegates: const [
            TajikMaterialLocalizationsDelegate(),
            TajikCupertinoLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Корню нужен только статус входа: обновление профиля не должно
          // перестраивать всю оболочку.
          home: ListenableSelector<AuthStatus>(
            listenable: _authController,
            selector: () => _authController.status,
            builder: (context, status, _) {
              final reducedMotion = MediaQuery.disableAnimationsOf(context);
              final duration = reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 260);

              final Widget child = switch ((status, _showWelcome)) {
                (AuthStatus.initializing, _) ||
                (
                  AuthStatus.unauthenticated,
                  null,
                ) => const _BootstrapScreen(key: ValueKey('auth-bootstrap')),
                (AuthStatus.unauthenticated, true) => Semantics(
                  key: const ValueKey('auth-welcome'),
                  scopesRoute: true,
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: 'Sabt',
                  child: WelcomeScreen(
                    onLogin: () =>
                        _continueFromWelcome(context, register: false),
                    onRegister: () =>
                        _continueFromWelcome(context, register: true),
                  ),
                ),
                (AuthStatus.unauthenticated, false) => Semantics(
                  key: const ValueKey('auth-login'),
                  scopesRoute: true,
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: context.l10n.loginTitle,
                  child: LoginScreen(
                    authController: _authController,
                    animateFromLaunch: _animateLoginFromLaunch,
                  ),
                ),
                (AuthStatus.authenticated, _) => _AppShell(
                  key: const ValueKey('auth-shell'),
                  viewModel: _viewModel,
                  authController: _authController,
                  routeActivity: _routeActivity,
                  pendingPush: _pendingPush,
                  navigatorKey: _navigatorKey,
                ),
              };

              return AnimatedSwitcher(
                duration: duration,
                reverseDuration: duration,
                switchInCurve: _authCurve,
                switchOutCurve: Curves.easeOut,
                transitionBuilder: (widget, animation) {
                  if (duration == Duration.zero) return widget;
                  final isIncoming = widget.key == child.key;
                  if (!isIncoming) {
                    return IgnorePointer(
                      child: ExcludeFocus(
                        child: ExcludeSemantics(
                          child: FadeTransition(
                            opacity: animation,
                            child: widget,
                          ),
                        ),
                      ),
                    );
                  }
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(
                        begin: 0.98,
                        end: 1.0,
                      ).animate(animation),
                      child: widget,
                    ),
                  );
                },
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BootstrapScreen extends StatefulWidget {
  const _BootstrapScreen({super.key});

  @override
  State<_BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends State<_BootstrapScreen> {
  Timer? _spinnerTimer;
  bool _showSpinner = false;

  @override
  void initState() {
    super.initState();
    // Показываем индикатор только если чтение токена затянулось дольше 400 мс,
    // чтобы не было короткой вспышки спиннера перед плавным перелётом логотипа.
    _spinnerTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _showSpinner = true);
    });
  }

  @override
  void dispose() {
    _spinnerTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: c.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.bg,
        body: Center(
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              const SabtLogo(height: 44),
              Transform.translate(
                offset: const Offset(0, 52),
                child: ExcludeSemantics(
                  excluding: !_showSpinner,
                  child: AnimatedOpacity(
                    opacity: _showSpinner ? 1 : 0,
                    duration: reducedMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: const Cubic(0.23, 1, 0.32, 1),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: c.primary,
                        semanticsLabel: context.l10n.loading,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell({
    super.key,
    required this.viewModel,
    required this.authController,
    required this.routeActivity,
    required this.pendingPush,
    required this.navigatorKey,
  });

  final StudioViewModel viewModel;
  final AuthController authController;
  final RouteActivityObserver routeActivity;
  final ValueNotifier<PushNotificationPayload?> pendingPush;
  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _tabIndex = 0;

  // Экраны вкладок создаём один раз: при переключении вкладки тот же экземпляр
  // виджета не перестраивается целиком (раньше «Ещё» с графиком строился заново).
  late final List<Widget> _tabs = [
    ScheduleScreen(viewModel: widget.viewModel),
    MoreScreen(
      viewModel: widget.viewModel,
      authController: widget.authController,
    ),
  ];

  // Пока поверх оболочки открыта шторка/диалог/страница, оболочка рисуется
  // готовым снимком: стеклянная навигация с двумя размытиями не пересчитывается
  // GPU на каждом кадре анимации (было ~30 мс на кадр → рывки при открытии).
  // Внешний вид идентичен; при изменении данных под модалкой снимок обновляется.
  final _snapshot = SnapshotController();

  @override
  void initState() {
    super.initState();
    widget.routeActivity.addListener(_syncSnapshot);
    widget.viewModel.addListener(_refreshSnapshot);
    widget.authController.addListener(_refreshSnapshot);
    widget.pendingPush.addListener(_consumePendingPush);
    _syncSnapshot();
    if (widget.pendingPush.value != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _consumePendingPush(),
      );
    }
  }

  void _consumePendingPush() {
    if (!mounted) return;
    final payload = widget.pendingPush.value;
    if (payload == null) return;
    widget.pendingPush.value = null;

    final nav = widget.navigatorKey.currentState;
    nav?.popUntil((route) => route.isFirst);
    if (_tabIndex != 0) {
      setState(() => _tabIndex = 0);
    }

    final targetDate = payload.parsedAppointmentDate;
    if (targetDate != null) {
      widget.viewModel.selectFilter(ScheduleFilter.all);
      widget.viewModel.selectDate(targetDate);
      unawaited(widget.viewModel.loadUnreadNotificationsCount());
      return;
    }

    nav?.push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(viewModel: widget.viewModel),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Смена языка/темы под открытой шторкой должна быть видна сразу.
    _refreshSnapshot();
  }

  @override
  void dispose() {
    widget.routeActivity.removeListener(_syncSnapshot);
    widget.viewModel.removeListener(_refreshSnapshot);
    widget.authController.removeListener(_refreshSnapshot);
    widget.pendingPush.removeListener(_consumePendingPush);
    _snapshot.dispose();
    super.dispose();
  }

  void _syncSnapshot() =>
      _snapshot.allowSnapshotting = widget.routeActivity.value;

  void _refreshSnapshot() {
    if (_snapshot.allowSnapshotting) {
      // Новый снимок делаем после того, как оболочка перестроится с новыми данными.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _snapshot.allowSnapshotting) _snapshot.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final statusBarBg = _tabIndex == 0 ? c.bg : c.groupedBg;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: c.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: SnapshotWidget(
        controller: _snapshot,
        mode: SnapshotMode.permissive,
        child: Scaffold(
          backgroundColor: statusBarBg,
          extendBody: true,
          body: IndexedStack(index: _tabIndex, children: _tabs),
          // Навигации нужен только счётчик бейджа: не перестраиваем её
          // на каждое изменение ViewModel (загрузки, аналитика, услуги…).
          bottomNavigationBar: ListenableSelector<int>(
            listenable: widget.viewModel,
            selector: () => widget.viewModel.activeTodayCount,
            builder: (context, activeTodayCount, _) => SabtBottomNav(
              currentIndex: _tabIndex,
              onTap: (idx) => setState(() => _tabIndex = idx),
              actionIcon: AppIcons.add,
              actionLabel: l10n.navNewBooking,
              onActionPressed: () async {
                final created = await showBookingSheet(
                  context,
                  viewModel: widget.viewModel,
                );
                if (created == true && mounted && _tabIndex != 0) {
                  setState(() => _tabIndex = 0);
                }
              },
              items: [
                SabtNavItem(
                  icon: AppIcons.calendar,
                  activeIcon: AppIcons.calendarBold,
                  label: l10n.navRecords,
                  badgeCount: activeTodayCount,
                ),
                SabtNavItem(
                  icon: AppIcons.category,
                  activeIcon: AppIcons.categoryBold,
                  label: l10n.navMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
