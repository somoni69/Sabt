import 'package:sabt/core/l10n/app_language.dart';
import 'package:sabt/core/utils/ru_dates.dart';

/// Полный типобезопасный словарь строк приложения Sabt (Русский + Тоҷикӣ).
class AppStrings {
  const AppStrings._(this.lang);

  final AppLanguage lang;

  static const ru = AppStrings._(AppLanguage.ru);
  static const tg = AppStrings._(AppLanguage.tg);

  static AppStrings of(AppLanguage language) =>
      language == AppLanguage.tg ? tg : ru;

  bool get _tj => lang == AppLanguage.tg;

  // --- Общие ---
  String get back => _tj ? 'Бозгашт' : 'Назад';
  String get close => _tj ? 'Пӯшидан' : 'Закрыть';
  String get cancel => _tj ? 'Бекор кардан' : 'Отмена';
  String get save => _tj ? 'Нигоҳ доштан' : 'Сохранить';
  String get delete => _tj ? 'Нест кардан' : 'Удалить';
  String get retry => _tj ? 'Такрор кардан' : 'Повторить';
  String get loading => _tj ? 'Боргирӣ…' : 'Загрузка…';
  String get select => _tj ? 'Интихоб кардан' : 'Выбрать';
  String get edit => _tj ? 'Иваз кардан' : 'Изменить';
  String get copy => _tj ? 'Нусха' : 'Копия';
  String get okGotIt => _tj ? 'Фаҳмо' : 'Понятно';
  String get minUnit => _tj ? 'дақ' : 'мин';
  String get yearShortSuffix => _tj ? 'с.' : 'г.';
  String copiedValue(String value) =>
      _tj ? 'Нусхабардорӣ шуд: $value' : 'Скопировано: $value';
  String get linkCopied =>
      _tj ? 'Пайванд нусхабардорӣ шуд' : 'Ссылка скопирована';

  // --- Нижняя навигация ---
  String get navRecords => _tj ? 'Сабтҳо' : 'Записи';
  String get navMore => _tj ? 'Бештар' : 'Ещё';
  String get navNewBooking => _tj ? 'Сабт' : 'Запись';

  // --- Приветствие ---
  String get welcomeIntro => _tj
      ? 'Сабти онлайн\nбарои устоҳо ва студияҳо'
      : 'Онлайн-запись\nдля мастеров и студий';
  String get welcomeGesture =>
      _tj ? 'Ба боло лағжонед ё пахш кунед' : 'Смахните вверх или нажмите';
  String get welcomeTitle =>
      _tj ? 'Сабт бе паёмнависӣ' : 'Запись без переписки';
  String get welcomeDescription => _tj
      ? 'Муштариён аз рӯи пайванди шумо хизматрасонӣ ва вақтро интихоб мекунанд. Сабт дарҳол дар ҷадвали шумо пайдо мешавад.'
      : 'Клиенты выбирают услугу и время по вашей ссылке. Вы сразу видите запись в расписании.';
  String get welcomeService => _tj ? 'Мӯйгирӣ' : 'Стрижка';

  // --- Авторизация (Вход, Регистрация, Восстановление) ---
  String get loginTitle =>
      _tj ? 'Вуруд ба кабинети шахсӣ' : 'Вход в личный кабинет';
  String get phoneLabel => _tj ? 'Рақами телефон' : 'Номер телефона';
  String get passwordLabel => _tj ? 'Рамз' : 'Пароль';
  String get passwordHint => _tj ? 'Рамзро ворид кунед' : 'Введите пароль';
  String get showPassword => _tj ? 'Нишон додани рамз' : 'Показать пароль';
  String get hidePassword => _tj ? 'Пинҳон кардани рамз' : 'Скрыть пароль';
  String get forgotPassword =>
      _tj ? 'Рамзро фаромӯш кардед?' : 'Забыли пароль?';
  String get loginButton => _tj ? 'Ворид шудан' : 'Войти';
  String retryAfterLabel(String formatted) =>
      _tj ? 'Пас аз $formatted такрор кунед' : 'Повторите через $formatted';
  String get noAccountPrompt =>
      _tj ? 'Ҳанӯз кабинет дар Sabt надоред?' : 'Ещё нет кабинета в Sabt?';
  String get createAccountByPhone =>
      _tj ? 'Эҷоди кабинет бо рақам' : 'Создать кабинет по номеру';
  String get errPhone9Digits => _tj
      ? 'Пас аз +992 ҳамаи 9 рақамро ворид кунед'
      : 'Введите 9 цифр номера после +992';
  String get errPasswordMin6 => _tj
      ? 'Рамзро ворид кунед (ҳадди ақал 6 аломат)'
      : 'Введите пароль (минимум 6 символов)';
  String get errPasswordMin8 => _tj
      ? 'Рамзи нав бояд ҳадди ақал 8 аломат дошта бошад'
      : 'Новый пароль должен содержать минимум 8 символов';
  String get errMin8Chars => _tj ? 'Ҳадди ақал 8 аломат' : 'Минимум 8 символов';
  String get errPasswordsMismatch =>
      _tj ? 'Рамзҳо мувофиқат намекунанд' : 'Пароли не совпадают';
  String get errEnterName =>
      _tj ? 'Номи худро ворид кунед' : 'Введите ваше имя';
  String get errEnterShortName => _tj ? 'Номро ворид кунед' : 'Введите имя';
  String get errEnterCompany => _tj
      ? 'Номи студия ё тиҷоратро ворид кунед'
      : 'Введите название студии или бизнеса';
  String get errEnter4DigitCode => _tj
      ? 'Рамзи 4-рақамаи SMS-ро ворид кунед'
      : 'Введите 4-значный код из SMS';

  String get registerTitle => _tj ? 'Бақайдгирии зуд' : 'Быстрая регистрация';
  String get registerSubtitle => _tj
      ? 'Рақамро бо SMS тасдиқ карда, фавран кабинет мекушоем'
      : 'Подтвердим номер по SMS и сразу откроем кабинет';
  String get smsCodeTitle => _tj ? 'Рамз аз SMS' : 'Код из SMS';
  String get smsCodeSubtitle => _tj
      ? 'Барои тасдиқ рамзи 4-рақама фиристодем'
      : 'Отправили 4-значный код для подтверждения';
  String get yourNameLabel => _tj ? 'Номи шумо' : 'Ваше имя';
  String get yourNameHint => _tj ? 'Масалан: Далер' : 'Например: Далер';
  String get companyNameLabel =>
      _tj ? 'Номи студия ё тиҷорат' : 'Название студии или бизнеса';
  String get companyNameHint =>
      _tj ? 'Масалан: Сартарошхонаи «Нур»' : 'Например: Барбершоп «Нур»';
  String get getSmsCodeButton =>
      _tj ? 'Гирифтани рамзи SMS' : 'Получить SMS-код';
  String get registerPrivacyPrefix => _tj
      ? 'Бо сабти ном шумо розӣ мешавед бо '
      : 'Регистрируясь, вы соглашаетесь с ';
  String get privacyPolicyLink =>
      _tj ? 'Сиёсати махфият' : 'Политикой конфиденциальности';
  String get registerOtpInfo => _tj
      ? 'Пас аз тасдиқ фавран кабинетро мекушоем ва рамз барои вуруди минбаъда дар SMS меояд.'
      : 'После подтверждения сразу откроем кабинет, а пароль для повторных входов придёт в SMS.';
  String get confirmAndLogin => _tj ? 'Тасдиқ ва вуруд' : 'Подтвердить и войти';
  String get resendCodeButton =>
      _tj ? 'Рамзро дубора фиристодан' : 'Отправить код ещё раз';
  String resendCountdown(int seconds) => _tj
      ? 'Фиристодани дубора пас аз $seconds сон.'
      : 'Повторная отправка через $seconds сек.';

  String get resetTitle =>
      _tj ? 'Барқароркунии дастрасӣ' : 'Восстановление доступа';
  String get resetSubtitle => _tj
      ? 'Барои таъини рамзи нав рамзи SMS мефиристем'
      : 'Отправим SMS-код, чтобы задать новый пароль';
  String get resetStep2Title => _tj ? 'Рамзи нав' : 'Новый пароль';
  String get resetStep2Subtitle => _tj
      ? 'Рамзи 4-рақамаи SMS ва рамзи навро ворид кунед'
      : 'Введите 4-значный код из SMS и задайте новый пароль';
  String get resetPhoneHint => _tj
      ? 'Рамз дар давоми 1 дақиқа ба рақами ба кабинети Sabt пайвастшуда меояд.'
      : 'Код придёт в течение 1 минуты на номер, привязанный к вашему кабинету Sabt.';
  String get sendSmsCodeButton =>
      _tj ? 'Фиристодани рамзи SMS' : 'Отправить SMS-код';
  String get newPasswordLabel => _tj ? 'Рамзи нав' : 'Новый пароль';
  String get savePasswordAndLogin =>
      _tj ? 'Нигоҳ доштани рамз ва вуруд' : 'Сохранить пароль и войти';

  // --- Расписание и записи ---
  String openCalendarSemantics(String dayLabel) =>
      _tj ? 'Кушодани тақвим. $dayLabel' : 'Открыть календарь. $dayLabel';
  String selectedDayCalendarSemantics(String dayLabel) => _tj
      ? '$dayLabel, рӯзи интихобшуда. Барои кушодани тақвим пахш кунед'
      : '$dayLabel, выбранный день. Нажмите, чтобы открыть календарь';
  String get notificationsTitle => _tj ? 'Огоҳиномаҳо' : 'Уведомления';
  String get scheduleLoadFailed => _tj
      ? 'Боргирии ҷадвал имконнопазир шуд'
      : 'Не удалось загрузить расписание';
  String get noFreeSlotsTitle =>
      _tj ? 'Вақтҳои холӣ нест' : 'Свободных окон нет';
  String noFreeSlotsSubtitle(String dayLabel) => _tj
      ? 'Дар $dayLabel аз рӯи ҷадвали ҷорӣ вақти холӣ нест.'
      : 'На $dayLabel нет доступных окон по текущему графику.';
  String freeSlotsHeader(int count) =>
      _tj ? 'Вақтҳои холӣ · $count' : 'Свободные окна · $count';
  String get slotFree => _tj ? 'Холӣ' : 'Свободно';
  String get slotBookCta => _tj ? '+ Сабт кардан' : '+ Записать';
  String freeSlotSemantics(String time, String subtitle) =>
      _tj ? '$time, $subtitle, сабт кардан' : '$time, $subtitle, записать';
  String get noAppointmentsTitle => _tj ? 'Сабтҳо нест' : 'Записей нет';
  String get noAppointmentsSubtitle => _tj
      ? '«+ Сабт»-ро пахш кунед ё вақти холиро интихоб намоед.'
      : 'Нажмите «+ Запись» или выберите свободное окно.';
  String get newAppointmentCta => _tj ? '+ Сабти нав' : '+ Новая запись';
  String get nearestFreeSlots =>
      _tj ? 'Вақтҳои холии наздиктарин' : 'Ближайшие свободные окна';

  // --- Детали записи ---
  String get appointmentDetailsTitle =>
      _tj ? 'Тафсилоти сабт' : 'Детали записи';
  String get withoutPhone => _tj ? 'Бе рақами телефон' : 'Без номера телефона';
  String get copyPhoneTooltip =>
      _tj ? 'Нусхабардории рақам' : 'Скопировать номер';
  String get serviceLabel => _tj ? 'Хизматрасонӣ' : 'Услуга';
  String get timeAndPriceLabel => _tj ? 'Вақт ва маблағ' : 'Время и сумма';
  String commentLine(String note) => _tj ? 'Шарҳ: $note' : 'Комментарий: $note';
  String get statusOneTapLabel =>
      _tj ? 'Ҳолати сабт (бо 1 пахш)' : 'Статус записи (в 1 касание)';
  String statusUpdatedToast(String statusLabel) =>
      _tj ? 'Ҳолат нав шуд: $statusLabel' : 'Статус обновлён: $statusLabel';
  String get deleteAppointmentButton =>
      _tj ? 'Нест кардани сабт' : 'Удалить запись';
  String get appointmentDeletedToast =>
      _tj ? 'Сабт нест карда шуд' : 'Запись удалена';

  // --- Создание записи ---
  String get newBookingTitle => _tj ? 'Сабти нав' : 'Новая запись';
  String get createBookingButton => _tj ? 'Эҷоди сабт' : 'Создать запись';
  String bookingAddedToast(String time) =>
      _tj ? 'Сабт ба соати $time илова шуд' : 'Запись на $time добавлена';
  String get noActiveServicesNotice => _tj
      ? 'Хизматрасониҳои фаъол ҳанӯз нестанд — сабт барои 30 дақ сохта мешавад.'
      : 'Активных услуг пока нет — запись будет создана на 30 мин.';
  String timeDayLabel(String dayLabel) =>
      _tj ? 'Вақт · $dayLabel' : 'Время · $dayLabel';
  String get contactForBooking =>
      _tj ? 'Тамос барои сабт' : 'Контакт для записи';
  String get nameHint => _tj ? 'Ном' : 'Имя';
  String get errPhoneAll9Digits => _tj
      ? 'Пас аз +992 ҳамаи 9 рақамро ворид кунед'
      : 'Введите все 9 цифр номера после +992';
  String get quickBookingPrefix =>
      _tj ? 'Сабти зуд фавран вақти ' : 'Быстрая запись сразу займёт слот ';
  String get quickBookingSuffix => _tj
      ? '-ро бе ворид кардани ном ва телефон банд мекунад.'
      : ' без ввода имени и телефона.';
  String get commentOptionalLabel =>
      _tj ? 'Шарҳ (ихтиёрӣ)' : 'Комментарий (необязательно)';
  String get commentHint => _tj
      ? 'Масалан: хоҳиш кард 1 соат пеш ёдоварӣ кунем'
      : 'Например: просил напомнить за час';
  String get chooseServiceTitle =>
      _tj ? 'Хизматрасониро интихоб кунед' : 'Выберите услугу';
  String get searchServiceHint =>
      _tj ? 'Ҷустуҷӯи хизматрасонӣ' : 'Поиск услуги';
  String noServicesFoundQuery(String query) => _tj
      ? 'Аз рӯи дархости «$query» хизматрасонӣ ёфт нашуд'
      : 'По запросу «$query» услуг не найдено';
  String servicePickerSemantics(
    String name,
    String price,
    int durationMinutes,
  ) => _tj
      ? 'Хизматрасонӣ: $name, $price, $durationMinutes дақ. Барои интихоби дигар пахш кунед'
      : 'Услуга: $name, $price, $durationMinutes мин. Нажмите, чтобы выбрать другую';
  String get periodMorning => _tj ? 'Субҳ' : 'Утро';
  String get periodDay => _tj ? 'Рӯз' : 'День';
  String get periodEvening => _tj ? 'Шом' : 'Вечер';
  String get noSlotsInPeriod =>
      _tj ? 'Вақти холӣ нест' : 'Свободных слотов нет';
  String get slotConflictWarning => _tj
      ? 'Бо сабти мавҷуда бархӯрд дорад'
      : 'Пересекается с существующей записью';
  String timeSlotSemantics(String time, {required bool busy}) => _tj
      ? (busy ? 'Вақт $time, банд аст' : 'Вақт $time')
      : (busy ? 'Время $time, занято' : 'Время $time');

  // --- Календарь ---
  String get pickDateTitle => _tj ? 'Санаро интихоб кунед' : 'Выберите дату';
  String get yesterday => _tj ? 'Дирӯз' : 'Вчера';
  String get today => _tj ? 'Имрӯз' : 'Сегодня';
  String get tomorrow => _tj ? 'Фардо' : 'Завтра';
  String showDateButton(String dateLabel) =>
      _tj ? 'Намоиши $dateLabel' : 'Показать $dateLabel';
  String get prevYear => _tj ? 'Соли гузашта' : 'Предыдущий год';
  String get nextYear => _tj ? 'Соли оянда' : 'Следующий год';
  String get prevMonth => _tj ? 'Моҳи гузашта' : 'Предыдущий месяц';
  String get nextMonth => _tj ? 'Моҳи оянда' : 'Следующий месяц';
  String get dayOffLower => _tj ? 'рӯзи истироҳат' : 'выходной';
  String get todayLower => _tj ? 'имрӯз' : 'сегодня';
  String appointmentsCountWords(int count) => _tj
      ? '$count сабт'
      : '$count ${RuDates.plural(count, 'запись', 'записи', 'записей')}';

  // --- Уведомления ---
  String get markAllReadTooltip => _tj ? 'Хондани ҳама' : 'Прочитать все';
  String get allNotificationsReadToast => _tj
      ? 'Ҳамаи огоҳиномаҳо хондашуда қайд шуданд'
      : 'Все уведомления отмечены прочитанными';
  String get notificationsLoadFailed => _tj
      ? 'Боргирии огоҳиномаҳо имконнопазир шуд'
      : 'Не удалось загрузить уведомления';
  String get noNotificationsTitle =>
      _tj ? 'Огоҳиномаҳо нест' : 'Уведомлений нет';
  String get noNotificationsSubtitle => _tj
      ? 'Дар ин ҷо сабтҳои нав, бекоркунӣ ва рӯйдодҳои муштариён пайдо мешаванд.'
      : 'Здесь появятся новые записи, отмены и события по клиентам.';
  String get defaultNotificationTitle => _tj ? 'Огоҳинома' : 'Уведомление';
  String get openInSchedule =>
      _tj ? 'Кушодан дар ҷадвал' : 'Открыть в расписании';

  // --- Вкладка «Ещё» и Язык ---
  String activeServicesSummary(int active, int total) =>
      _tj ? 'Фаъол $active аз $total' : 'Активно $active из $total';
  String get onlineBookingSection => _tj ? 'Сабти онлайн' : 'Онлайн-запись';
  String get tapToCopyLink => _tj
      ? 'Барои нусхабардории пайванд пахш кунед'
      : 'Нажмите, чтобы скопировать ссылку';
  String get acceptOnlineBookings =>
      _tj ? 'Қабули сабтҳои онлайн' : 'Принимать записи онлайн';
  String get onlineBookingOpen =>
      _tj ? 'Саҳифа барои сабт кушода аст' : 'Витрина открыта для записи';
  String get onlineBookingPaused =>
      _tj ? 'Сабт муваққатан қатъ аст' : 'Запись временно на паузе';
  String get onlineBookingEnabledToast =>
      _tj ? 'Сабти онлайн фаъол шуд' : 'Онлайн-запись включена';
  String get onlineBookingPausedToast =>
      _tj ? 'Сабти онлайн қатъ шуд' : 'Онлайн-запись на паузе';
  String get workSettingsSection => _tj ? 'Танзимоти кор' : 'Настройки работы';
  String get servicesAndPrices =>
      _tj ? 'Хизматрасониҳо ва нархҳо' : 'Услуги и цены';
  String get workScheduleTitle => _tj ? 'Ҷадвали корӣ' : 'График работы';
  String get appSection => _tj ? 'Барнома' : 'Приложение';
  String get languageTitle => _tj ? 'Забон' : 'Язык';
  String get languageSheetTitle => _tj ? 'Забони барнома' : 'Язык приложения';
  String languageChangedToast(AppLanguage next) => next == AppLanguage.tg
      ? 'Забон иваз шуд: Тоҷикӣ'
      : 'Язык изменён: Русский';
  String get profileFallback => _tj ? 'Профил' : 'Профиль';
  String get accountSettingsFallback =>
      _tj ? 'Танзимоти аккаунт' : 'Настройки аккаунта';
  String profileCardSemantics(String name, String subtitle) =>
      _tj ? 'Профил, $name, $subtitle' : 'Профиль, $name, $subtitle';

  // --- Аналитика (график выручки) ---
  String get noRevenueMonth => _tj
      ? 'Барои моҳи ҷорӣ маълумоти даромад нест'
      : 'Нет данных по выручке за текущий месяц';
  String get noRevenueWeek => _tj
      ? 'Барои ҳафтаи ҷорӣ маълумоти даромад нест'
      : 'Нет данных по выручке за текущую неделю';
  String periodToggleSemantics(String label) => _tj
      ? 'Давра: $label. Барои иваз кардан пахш кунед'
      : 'Период: $label. Нажмите, чтобы переключить';

  // --- Услуги ---
  String get addServiceButton =>
      _tj ? 'Илова кардани хизматрасонӣ' : 'Добавить услугу';
  String get serviceAddedToast =>
      _tj ? 'Хизматрасонӣ илова шуд' : 'Услуга добавлена';
  String get serviceSavedToast =>
      _tj ? 'Хизматрасонӣ нигоҳ дошта шуд' : 'Услуга сохранена';
  String get serviceDeletedToast =>
      _tj ? 'Хизматрасонӣ нест шуд' : 'Услуга удалена';
  String get servicesLoadFailed => _tj
      ? 'Боргирии хизматрасониҳо имконнопазир шуд'
      : 'Не удалось загрузить услуги';
  String get noServicesTitle =>
      _tj ? 'Хизматрасониҳо ҳанӯз нестанд' : 'Услуг пока нет';
  String get noServicesAdminSubtitle => _tj
      ? 'Аввалин хизматрасониро илова кунед, то муштариён ва устоҳо ҳангоми сабт интихоб карда тавонанд.'
      : 'Добавьте первую услугу, чтобы клиенты и мастера могли выбирать её при записи.';
  String get noServicesStaffSubtitle => _tj
      ? 'Маъмур ҳанӯз ба феҳрист хизматрасонӣ илова накардааст.'
      : 'Администратор пока не добавил услуги в каталог.';
  String catalogHeader(int count) =>
      _tj ? 'ФЕҲРИСТ · $count' : 'КАТАЛОГ · $count';
  String toggleServiceSemantics(String name) =>
      _tj ? 'Фаъол кардани хизматрасонӣ $name' : 'Включить услугу $name';
  String get editServiceTitle =>
      _tj ? 'Таҳрири хизматрасонӣ' : 'Редактировать услугу';
  String get newServiceTitle => _tj ? 'Хизматрасонии нав' : 'Новая услуга';
  String get serviceNameLabel => _tj ? 'Ном' : 'Название';
  String get serviceNameHint => _tj ? 'Номи хизматрасонӣ' : 'Название услуги';
  String get errServiceNameEmpty =>
      _tj ? 'Номи хизматрасониро ворид кунед' : 'Введите название услуги';
  String get priceTjsLabel => _tj ? 'Нарх (TJS)' : 'Цена (TJS)';
  String get durationMinLabel => _tj ? 'Давомнокӣ (дақ)' : 'Длительность (мин)';
  String get descriptionOptionalLabel =>
      _tj ? 'Тавсиф (ихтиёрӣ)' : 'Описание (необязательно)';
  String get descriptionServiceHint => _tj
      ? 'Мухтасар дар бораи хизматрасонӣ барои муштариён'
      : 'Коротко об услуге для клиентов';
  String get addToCatalogButton =>
      _tj ? 'Илова ба феҳрист' : 'Добавить в каталог';
  String get deleteServiceButton =>
      _tj ? 'Нест кардани хизматрасонӣ' : 'Удалить услугу';
  String confirmDeleteService(String name) => _tj
      ? '«$name»-ро аз феҳрист нест кунем?'
      : 'Удалить «$name» из каталога?';

  // --- График работы ---
  String get resetScheduleTitle =>
      _tj ? 'Аз нав танзим кардани ҷадвал?' : 'Сбросить расписание?';
  String get resetScheduleButton => _tj ? 'Аз нав' : 'Сбросить';
  String get resetScheduleTooltip =>
      _tj ? 'Аз нав танзим кардани ҷадвал' : 'Сбросить расписание';
  String get resetScheduleBody => _tj
      ? 'Ҳамаи рӯзҳои корӣ муваққатан бекор мешаванд, то ҷадвалро аз нав созед.'
      : 'Все рабочие дни будут временно сняты, чтобы вы могли собрать график заново.';
  String get scheduleSavedToast =>
      _tj ? 'Ҷадвал нигоҳ дошта шуд' : 'График сохранён';
  String get scheduleNotLoadedTitle =>
      _tj ? 'Боргирии ҷадвал имконнопазир шуд' : 'Не удалось загрузить график';
  String get scheduleEmptyTitle =>
      _tj ? 'Ҷадвал таъин нашудааст' : 'График не задан';
  String get scheduleEmptySubtitle => _tj
      ? 'Дар система ҳанӯз рӯзҳои корӣ танзим нашудаанд.'
      : 'В системе пока не настроены рабочие дни.';
  String get enableAtLeastOneDay => _tj
      ? 'Ҳадди ақал як рӯзи кориро фаъол кунед'
      : 'Включите хотя бы один рабочий день';
  String get scheduleClientHint => _tj
      ? 'Аз рӯи ин ҷадвал муштариён вақтҳои холиро мебинанд'
      : 'По этому графику клиенты видят свободные окна';
  String get customScheduleOption => _tj ? 'Ҷадвали худ' : 'Свой график';
  String get workingDaysHeader => _tj ? 'РӮЗҲОИ КОРӢ' : 'РАБОЧИЕ ДНИ';
  String get noDaysOff => _tj ? 'Бе истироҳат' : 'Без выходных';
  String daysOffCount(int count) => _tj
      ? '$count рӯзи истироҳат'
      : '$count ${RuDates.plural(count, 'выходной', 'выходных', 'выходных')}';
  String get shiftStartLabel => _tj ? 'Оғоз' : 'Начало';
  String get shiftEndLabel => _tj ? 'Анҷом' : 'Конец';
  String get workStartPickerTitle => _tj ? 'Оғози кор' : 'Начало работы';
  String get workEndPickerTitle => _tj ? 'Анҷоми кор' : 'Окончание работы';
  String get breakLabel => _tj ? 'Танаффус' : 'Перерыв';
  String get breakStartLabel => _tj ? 'Оғози танаффус' : 'Начало перерыва';
  String get breakEndLabel => _tj ? 'Анҷоми танаффус' : 'Конец перерыва';
  String get shiftTooShortForBreak => _tj
      ? 'Рӯзи корӣ барои танаффус хеле кӯтоҳ аст'
      : 'Рабочий день слишком короткий для перерыва';
  String timeEarlierTooltip(String base) =>
      _tj ? '$base барвақттар' : '$base раньше';
  String timeLaterTooltip(String base) => _tj ? '$base дертар' : '$base позже';
  String get differentHoursPerDay =>
      _tj ? 'Соатҳои гуногун дар рӯзҳо' : 'Разные часы по дням';
  String get configureEachDaySeparately =>
      _tj ? 'Ҳар рӯзро алоҳида танзим кунед' : 'Настроить каждый день отдельно';
  String get dayOffTitle => _tj ? 'Истироҳат' : 'Выходной';
  String readOnlyWithBreak(String hours, String breakRange) =>
      _tj ? '$hours · танаффус $breakRange' : '$hours · перерыв $breakRange';

  // --- Профиль и сессии ---
  String get profileTitle => _tj ? 'Профил' : 'Профиль';
  String get logoutTooltip => _tj ? 'Баромадан' : 'Выйти';
  String get logoutConfirmTitle =>
      _tj ? 'Аз аккаунт мебароед?' : 'Выйти из аккаунта?';
  String get logoutConfirmBody => _tj
      ? 'Токени ин дастгоҳ бекор мешавад ва барои вуруди навбатӣ дубора рақам ва рамз лозим мешавад.'
      : 'Токен этого устройства будет отозван, и для входа снова потребуется номер и пароль.';
  String get editProfileButton => _tj ? 'Таҳрири профил' : 'Изменить профиль';
  String get changePasswordButton =>
      _tj ? 'Иваз кардани рамз' : 'Поменять пароль';
  String get deleteAccountButton =>
      _tj ? 'Нест кардани аккаунт' : 'Удалить аккаунт';
  String get privacyPolicyTitle =>
      _tj ? 'Сиёсати махфият' : 'Политика конфиденциальности';
  String get sabtUserFallback => _tj ? 'Корбари Sabt' : 'Пользователь Sabt';

  String get saveChangesButton =>
      _tj ? 'Нигоҳ доштани тағйирот' : 'Сохранить изменения';
  String get profileUpdatedToast => _tj ? 'Профил нав шуд' : 'Профиль обновлён';
  String get nameLabel => _tj ? 'Ном' : 'Имя';
  String get specialtyOptionalLabel =>
      _tj ? 'Ихтисос (ихтиёрӣ)' : 'Специализация (необязательно)';
  String get specialtyHint => _tj
      ? 'Масалан: Сартарош, устои универсал'
      : 'Например: Барбер, мастер-универсал';
  String get aboutOptionalLabel =>
      _tj ? 'Дар бораи худ (ихтиёрӣ)' : 'О себе (необязательно)';
  String get aboutHint =>
      _tj ? 'Тавсифи кӯтоҳ барои муштариён' : 'Короткое описание для клиентов';

  String get savePasswordButton =>
      _tj ? 'Нигоҳ доштани рамз' : 'Сохранить пароль';
  String get passwordUpdatedToast =>
      _tj ? 'Рамз бомуваффақият нав шуд' : 'Пароль успешно обновлён';
  String get confirmPasswordLabel =>
      _tj ? 'Тасдиқи рамз' : 'Подтверждение пароля';
  String get repeatPasswordHint =>
      _tj ? 'Рамзро такрор кунед' : 'Повторите пароль';

  String get deleteAccountTitle =>
      _tj ? 'Нест кардани аккаунт' : 'Удаление аккаунта';
  String get deleteAccountWarning => _tj
      ? 'Ин амал бебозгашт аст. Ширкат, хизматрасониҳо, танзимот ва ҳамаи сабтҳо нест мешаванд.'
      : 'Это действие необратимо. Будет удалена компания, услуги, настройки и все записи.';
  String get deleteAccountSmsPrompt => _tj
      ? 'Рамзи SMS барои тасдиқ ба рақами пайвастшуда меояд:'
      : 'SMS-код подтверждения придёт на привязанный номер:';
  String get confirmDeleteTitle =>
      _tj ? 'Тасдиқи несткунӣ' : 'Подтверждение удаления';
  String get deleteForeverButton =>
      _tj ? 'Аккаунтро ҳамешагӣ нест кардан' : 'Удалить аккаунт навсегда';
  String deleteEnterCodePrompt(String phone) => _tj
      ? 'Рамзи 4-рақамаи SMS-ро, ки ба $phone фиристода шуд, ворид кунед'
      : 'Введите 4-значный код из SMS, отправленный на $phone';

  String get privacyPoint1Title =>
      _tj ? 'Кадом маълумот истифода мешавад' : 'Какие данные используются';
  String get privacyPoint1Body => _tj
      ? 'Ном, рақами телефон ва маълумоти кории студия танҳо барои вуруд ба кабинет ва идоракунии сабтҳои муштариён истифода мешаванд.'
      : 'Имя, номер телефона и рабочие данные студии используются только для входа в кабинет и управления записями клиентов.';
  String get privacyPoint2Title =>
      _tj ? 'Бе реклама ва пайгирӣ' : 'Без рекламы и трекинга';
  String get privacyPoint2Body => _tj
      ? 'Sabt амалҳоро дар барномаҳои дигар пайгирӣ намекунад ва маълумоти шахсиро ба шабакаҳои рекламавӣ намедиҳад.'
      : 'Sabt не отслеживает действия в других приложениях и не передаёт персональные данные рекламным сетям.';
  String get privacyPoint3Title =>
      _tj ? 'Идоракунӣ ва несткунӣ' : 'Управление и удаление';
  String get privacyPoint3Body => _tj
      ? 'Шумо метавонед дар ҳар вақт дар бахши «Профил» профилро таҳрир кунед, сеансҳои фаъолро анҷом диҳед ё аккаунтро нест кунед.'
      : 'Вы можете изменить профиль, завершить активные сессии или удалить аккаунт в любое время в разделе «Профиль».';
  String get fullPolicyTitle =>
      _tj ? 'Нусхаи пурраи ҳуҷҷат' : 'Полная версия документа';
  String get copyLinkButton =>
      _tj ? 'Нусхабардории пайванд' : 'Скопировать ссылку';

  String get activeSessionsTitle => _tj ? 'Сеансҳои фаъол' : 'Активные сессии';
  String get sessionTerminatedToast =>
      _tj ? 'Сеанс анҷом ёфт' : 'Сеанс завершён';
  String get otherSessionsTerminatedToast => _tj
      ? 'Ҳамаи сеансҳои дигар анҷом ёфтанд'
      : 'Все остальные сеансы завершены';
  String get noActiveSessions =>
      _tj ? 'Сеансҳои фаъол ёфт нашуданд.' : 'Активных сеансов не найдено.';
  String get terminateOtherSessionsButton => _tj
      ? 'Анҷом додани ҳамаи сеансҳои дигар'
      : 'Завершить все остальные сеансы';
  String get currentSessionBadge => _tj ? 'Ҷорӣ' : 'Текущий';
  String get terminateSessionTooltip =>
      _tj ? 'Анҷом додани сеанс' : 'Завершить сеанс';
}
