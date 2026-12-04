import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/app/theme/app_theme.dart';
import 'package:sabt_lite/data/repositories/studio_api_repository.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/auth/ui/login_screen.dart';
import 'package:sabt_lite/ui/features/more/more_screen.dart';
import 'package:sabt_lite/ui/features/schedule/schedule_screen.dart';
import 'package:sabt_lite/ui/features/schedule/widgets/booking_sheet.dart';
import 'package:sabt_lite/ui/features/studio/studio_view_model.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Корневой виджет `Sabt Business Lite` с авторизацией Sabt API и светлой темой.
class SabtLiteApp extends StatefulWidget {
  const SabtLiteApp({super.key, this.viewModel, this.authController});

  final StudioViewModel? viewModel;
  final AuthController? authController;

  @override
  State<SabtLiteApp> createState() => _SabtLiteAppState();
}

class _SabtLiteAppState extends State<SabtLiteApp> {
  late final StudioViewModel _viewModel;
  late final AuthController _authController;
  late final bool _ownsViewModel;
  late final bool _ownsAuthController;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _ownsAuthController = widget.authController == null;
    _authController = widget.authController ?? AuthController();
    _viewModel =
        widget.viewModel ??
        StudioViewModel(
          repository: StudioApiRepository(dio: _authController.dio),
        );

    _authController.addListener(_onAuthChanged);
    _viewModel.bindUser(_authController.user);

    if (_authController.status == AuthStatus.initializing) {
      unawaited(_authController.initialize());
    }
  }

  void _onAuthChanged() {
    _viewModel.bindUser(_authController.user);
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    if (_ownsViewModel) _viewModel.dispose();
    if (_ownsAuthController) _authController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sabt Lite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ListenableBuilder(
        listenable: _authController,
        builder: (context, _) {
          return switch (_authController.status) {
            AuthStatus.initializing => const _BootstrapScreen(),
            AuthStatus.unauthenticated => LoginScreen(
              authController: _authController,
            ),
            AuthStatus.authenticated => _AppShell(
              viewModel: _viewModel,
              authController: _authController,
            ),
          };
        },
      ),
    );
  }
}

class _BootstrapScreen extends StatelessWidget {
  const _BootstrapScreen();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SabtLogo(height: 44),
            const SizedBox(height: 24),
            SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: c.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell({required this.viewModel, required this.authController});

  final StudioViewModel viewModel;
  final AuthController authController;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final statusBarBg = _tabIndex == 0 ? c.bg : c.groupedBg;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: c.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: statusBarBg,
        extendBody: true,
        body: IndexedStack(
          index: _tabIndex,
          children: [
            ScheduleScreen(viewModel: widget.viewModel),
            MoreScreen(
              viewModel: widget.viewModel,
              authController: widget.authController,
            ),
          ],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) => SabtBottomNav(
            currentIndex: _tabIndex,
            onTap: (idx) => setState(() => _tabIndex = idx),
            actionIcon: AppIcons.add,
            actionLabel: 'Запись',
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
                label: 'Записи',
                badgeCount: widget.viewModel.activeTodayCount,
              ),
              const SabtNavItem(
                icon: AppIcons.category,
                activeIcon: AppIcons.categoryBold,
                label: 'Ещё',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
