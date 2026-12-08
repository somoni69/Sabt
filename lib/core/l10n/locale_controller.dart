import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/l10n/app_language.dart';
import 'package:sabt/core/l10n/app_strings.dart';
import 'package:sabt/core/l10n/locale_storage.dart';

/// Контроллер текущего языка приложения с сохранением между запусками.
class LocaleController extends ChangeNotifier {
  LocaleController({
    LocaleStorage? storage,
    AppLanguage initialLanguage = AppLanguage.ru,
  }) : _storage = storage ?? SecureLocaleStorage(),
       _language = initialLanguage;

  final LocaleStorage _storage;
  AppLanguage _language;
  bool _disposed = false;

  AppLanguage get language => _language;
  Locale get locale => _language.locale;
  AppStrings get strings => AppStrings.of(_language);

  Future<void> load() async {
    try {
      final saved = await _storage.readLanguage();
      if (_disposed || saved == null || saved == _language) return;
      _language = saved;
      notifyListeners();
    } catch (_) {
      // При сбое хранилища оставляем язык по умолчанию.
    }
  }

  Future<void> setLanguage(AppLanguage next) async {
    if (_language == next) return;
    _language = next;
    if (!_disposed) notifyListeners();
    try {
      await _storage.saveLanguage(next);
    } catch (_) {
      // Локальная смена языка уже применена в UI.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// InheritedNotifier для мгновенного перестроения UI при смене языка.
class SabtLocaleScope extends InheritedNotifier<LocaleController> {
  const SabtLocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController? maybeControllerOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SabtLocaleScope>()?.notifier;

  static LocaleController controllerOf(BuildContext context) {
    final controller = maybeControllerOf(context);
    assert(controller != null, 'SabtLocaleScope не найден выше по дереву');
    return controller!;
  }

  static AppLanguage languageOf(BuildContext context) =>
      maybeControllerOf(context)?.language ?? AppLanguage.ru;
}

extension SabtL10nContext on BuildContext {
  AppLanguage get lang => SabtLocaleScope.languageOf(this);
  AppStrings get l10n => AppStrings.of(lang);
  LocaleController? get maybeLocaleController =>
      SabtLocaleScope.maybeControllerOf(this);
}

/// Делегаты системных Material/Cupertino строк для `Locale('tg')`:
/// так как Flutter SDK не поставляет встроенную локализацию для таджикского,
/// системные подписи (копировать/вставить и т. д.) аккуратно берутся из `ru`.
class TajikMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const TajikMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tg';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      GlobalMaterialLocalizations.delegate.load(const Locale('ru'));

  @override
  bool shouldReload(covariant TajikMaterialLocalizationsDelegate old) => false;
}

class TajikCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const TajikCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tg';

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      GlobalCupertinoLocalizations.delegate.load(const Locale('ru'));

  @override
  bool shouldReload(covariant TajikCupertinoLocalizationsDelegate old) => false;
}
