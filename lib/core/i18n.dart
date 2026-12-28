import '../models/issue.dart';

enum AppLang { en, ru, uz }

class S {
  S(this.lang);
  final AppLang lang;

  String get brand => 'FIXMAP';

  String get district => switch (lang) {
        AppLang.ru => 'Городской атлас',
        AppLang.uz => 'Shahar atlasi',
        AppLang.en => 'City Atlas',
      };

  // Navigation
  String get navMap => switch (lang) {
        AppLang.ru => 'Карта',
        AppLang.uz => 'Xarita',
        AppLang.en => 'Map',
      };
  String get navReport => switch (lang) {
        AppLang.ru => 'Сообщить',
        AppLang.uz => 'Xabar',
        AppLang.en => 'Report',
      };
  String get navStats => switch (lang) {
        AppLang.ru => 'Статистика',
        AppLang.uz => 'Statistika',
        AppLang.en => 'Stats',
      };
  String get navAccount => switch (lang) {
        AppLang.ru => 'Профиль',
        AppLang.uz => 'Profil',
        AppLang.en => 'Account',
      };
  String get navStaff => switch (lang) {
        AppLang.ru => 'Штаб',
        AppLang.uz => 'Xodimlar',
        AppLang.en => 'Staff',
      };

  // Theme & Language
  String get themeModeTooltip => switch (lang) {
        AppLang.ru => 'Тема оформления',
        AppLang.uz => 'Mavzu',
        AppLang.en => 'Theme mode',
      };
  String get languageTooltip => switch (lang) {
        AppLang.ru => 'Язык',
        AppLang.uz => 'Til',
        AppLang.en => 'Language',
      };
  String get lightTheme => switch (lang) {
        AppLang.ru => 'Светлая',
        AppLang.uz => 'Yorug‘',
        AppLang.en => 'Light',
      };
  String get darkTheme => switch (lang) {
        AppLang.ru => 'Тёмная',
        AppLang.uz => 'Tungi',
        AppLang.en => 'Dark',
      };
  String get systemTheme => switch (lang) {
        AppLang.ru => 'Система',
        AppLang.uz => 'Tizim',
        AppLang.en => 'System',
      };

  // City Atlas / Map
  String get priorityQueue => switch (lang) {
        AppLang.ru => 'Приоритетные заявки',
        AppLang.uz => 'Ustuvor murojaatlar',
        AppLang.en => 'Priority queue',
      };
  String get allCategories => switch (lang) {
        AppLang.ru => 'Все категории',
        AppLang.uz => 'Barcha turlar',
        AppLang.en => 'All categories',
      };
  String get allStatuses => switch (lang) {
        AppLang.ru => 'Все статусы',
        AppLang.uz => 'Barcha holatlar',
        AppLang.en => 'All statuses',
      };
  String issuesCount(int count) => switch (lang) {
        AppLang.ru => '$count заявок',
        AppLang.uz => '$count ta murojaat',
        AppLang.en => '$count issues',
      };
  String get zoomIn => switch (lang) {
        AppLang.ru => 'Приблизить',
        AppLang.uz => 'Yaqinlashtirish',
        AppLang.en => 'Zoom in',
      };
  String get zoomOut => switch (lang) {
        AppLang.ru => 'Отдалить',
        AppLang.uz => 'Uzoqlashtirish',
        AppLang.en => 'Zoom out',
      };
  String get myLocation => switch (lang) {
        AppLang.ru => 'Моё местоположение',
        AppLang.uz => 'Mening joylashuvim',
        AppLang.en => 'My location',
      };
  String get locating => switch (lang) {
        AppLang.ru => 'Определение местоположения…',
        AppLang.uz => 'Joylashuv aniqlanmoqda…',
        AppLang.en => 'Locating…',
      };
  String get locationUnavailable => switch (lang) {
        AppLang.ru => 'Не удалось получить геолокацию. Разрешите доступ в браузере.',
        AppLang.uz => 'Joylashuvni aniqlab bo‘lmadi. Brauzerda ruxsat bering.',
        AppLang.en => 'Location unavailable. Please allow location access in your browser.',
      };
  String get noMatchingIssues => switch (lang) {
        AppLang.ru => 'Нет заявок по выбранным фильтрам.',
        AppLang.uz => 'Tanlangan filtrlar bo‘yicha murojaatlar yo‘q.',
        AppLang.en => 'No issues match these filters.',
      };
  String get clearFilters => switch (lang) {
        AppLang.ru => 'Сбросить',
        AppLang.uz => 'Tozalash',
        AppLang.en => 'Clear',
      };

  // Report Screen
  String get reportTitle => switch (lang) {
        AppLang.ru => 'Сообщить о проблеме',
        AppLang.uz => 'Muammo haqida xabar berish',
        AppLang.en => 'Report an issue',
      };
  String get reportSub => switch (lang) {
        AppLang.ru => 'Добавьте фото, укажите место и отправьте.',
        AppLang.uz => 'Rasm qo‘shing, joyni belgilang va yuboring.',
        AppLang.en => 'Add a photo, pin the spot, and send.',
      };
  String get submitReport => switch (lang) {
        AppLang.ru => 'Отправить',
        AppLang.uz => 'Yuborish',
        AppLang.en => 'Submit report',
      };
  String get sending => switch (lang) {
        AppLang.ru => 'Отправка…',
        AppLang.uz => 'Yuborilmoqda…',
        AppLang.en => 'Sending…',
      };
  String get saveOffline => switch (lang) {
        AppLang.ru => 'Сохранить офлайн',
        AppLang.uz => 'Oflayn saqlash',
        AppLang.en => 'Save offline',
      };
  String get savedOfflineMsg => switch (lang) {
        AppLang.ru => 'Сохранено офлайн. Будет отправлено при подключении.',
        AppLang.uz => 'Oflayn saqlandi. Internet ulanganda yuboriladi.',
        AppLang.en => 'Saved offline. Will send when back online.',
      };
  String get onlineLabel => switch (lang) {
        AppLang.ru => 'Онлайн',
        AppLang.uz => 'Onlayn',
        AppLang.en => 'Online',
      };
  String get offlineLabel => switch (lang) {
        AppLang.ru => 'Офлайн',
        AppLang.uz => 'Oflayn',
        AppLang.en => 'Offline',
      };
  String queuedOffline(int count) => switch (lang) {
        AppLang.ru => 'В очереди офлайн: $count',
        AppLang.uz => 'Oflayn navbatda: $count',
        AppLang.en => '$count queued offline report(s)',
      };
  String get syncNow => switch (lang) {
        AppLang.ru => 'Отправить сейчас',
        AppLang.uz => 'Hozir yuborish',
        AppLang.en => 'Sync now',
      };
  String get stepLocation => switch (lang) {
        AppLang.ru => '1. Местоположение',
        AppLang.uz => '1. Joylashuv',
        AppLang.en => '1. Location',
      };
  String get tapMapHint => switch (lang) {
        AppLang.ru => 'Нажмите на карту, чтобы поставить метку.',
        AppLang.uz => 'Belgi qo‘yish uchun xaritani bosing.',
        AppLang.en => 'Tap anywhere on the map to place the pin.',
      };
  String nearbyReports(int count) => switch (lang) {
        AppLang.ru => 'Похожие заявки рядом ($count)',
        AppLang.uz => 'Yaqin atrofdagi murojaatlar ($count)',
        AppLang.en => 'Nearby reports ($count)',
      };
  String get stepCategorySeverity => switch (lang) {
        AppLang.ru => '2. Категория и важность',
        AppLang.uz => '2. Tur va muhimlik',
        AppLang.en => '2. Category & Severity',
      };
  String get severity => switch (lang) {
        AppLang.ru => 'Важность',
        AppLang.uz => 'Muhimlik',
        AppLang.en => 'Severity',
      };
  String get stepPhotoNote => switch (lang) {
        AppLang.ru => '3. Фото и комментарий',
        AppLang.uz => '3. Rasm va izoh',
        AppLang.en => '3. Photo & Note',
      };
  String get addPhotoOptional => switch (lang) {
        AppLang.ru => 'Добавить фото (необязательно)',
        AppLang.uz => 'Rasm qo‘shish (ixtiyoriy)',
        AppLang.en => 'Add photo (optional)',
      };
  String get shortNoteHint => switch (lang) {
        AppLang.ru => 'Короткий комментарий (необязательно)',
        AppLang.uz => 'Qisqa izoh (ixtiyoriy)',
        AppLang.en => 'Short note (optional)',
      };
  String suggestedLabel(String cat, int sev) => switch (lang) {
        AppLang.ru => 'Подсказка ИИ: $cat · Важность $sev/5',
        AppLang.uz => 'AI tavsiyasi: $cat · Muhimlik $sev/5',
        AppLang.en => 'Suggested: $cat · Severity $sev/5',
      };

  // Issue Detail & Actions
  String get confirmBtn => switch (lang) {
        AppLang.ru => 'Подтвердить (+1)',
        AppLang.uz => 'Tasdiqlash (+1)',
        AppLang.en => 'Confirm (+1)',
      };
  String get confirmedLabel => switch (lang) {
        AppLang.ru => 'Подтверждено',
        AppLang.uz => 'Tasdiqlandi',
        AppLang.en => 'Confirmed',
      };
  String get followBtn => switch (lang) {
        AppLang.ru => 'Следить',
        AppLang.uz => 'Kuzatish',
        AppLang.en => 'Follow',
      };
  String get followingBtn => switch (lang) {
        AppLang.ru => 'Вы следите',
        AppLang.uz => 'Kuzatilmoqda',
        AppLang.en => 'Following',
      };
  String get reopenBtn => switch (lang) {
        AppLang.ru => 'Не исправлено — открыть снова',
        AppLang.uz => 'Tuzatilmagan — qayta ochish',
        AppLang.en => 'Not fixed — reopen',
      };
  String get privacyNote => switch (lang) {
        AppLang.ru => 'Данные заявителя скрыты. Лица и номера размываются.',
        AppLang.uz => 'Murojaatchi ma’lumotlari maxfiy. Yuzlar va raqamlar xiralashtiriladi.',
        AppLang.en => 'Reporter details are private. Faces and licence plates are blurred.',
      };
  String get reportsLabel => switch (lang) {
        AppLang.ru => 'Заявок',
        AppLang.uz => 'Murojaatlar',
        AppLang.en => 'Reports',
      };
  String get crewLabel => switch (lang) {
        AppLang.ru => 'Бригада',
        AppLang.uz => 'Brigada',
        AppLang.en => 'Crew',
      };
  String get priorityScore => switch (lang) {
        AppLang.ru => 'Индекс приоритета',
        AppLang.uz => 'Ustuvorlik bali',
        AppLang.en => 'Priority score',
      };
  String get severityPointsLabel => switch (lang) {
        AppLang.ru => 'Важность (×12, макс. 60)',
        AppLang.uz => 'Muhimlik (×12, maks. 60)',
        AppLang.en => 'Severity (×12, max 60)',
      };
  String get confirmPointsLabel => switch (lang) {
        AppLang.ru => 'Подтверждения (×4, макс. 20)',
        AppLang.uz => 'Tasdiqlar (×4, maks. 20)',
        AppLang.en => 'Confirmations (×4, max 20)',
      };
  String get nearPlaceDefaultLabel => switch (lang) {
        AppLang.ru => 'Рядом со школой или больницей (+14)',
        AppLang.uz => 'Maktab yoki shifoxona yaqinida (+14)',
        AppLang.en => 'Near school or hospital (+14)',
      };
  String nearPlaceNamedLabel(String name, int meters) => switch (lang) {
        AppLang.ru => 'Рядом: $name ($meters м)',
        AppLang.uz => 'Yaqin: $name ($meters m)',
        AppLang.en => 'Near $name ($meters m)',
      };
  String get daysOpenLabel => switch (lang) {
        AppLang.ru => 'Дней открыта (макс. 6)',
        AppLang.uz => 'Ochiq kunlar (maks. 6)',
        AppLang.en => 'Days open (max 6)',
      };
  String get beforeAfterTitle => switch (lang) {
        AppLang.ru => 'До / После',
        AppLang.uz => 'Oldin / Keyin',
        AppLang.en => 'Before / After',
      };

  // Dashboard / Stats
  String get statsTitle => switch (lang) {
        AppLang.ru => 'Статистика ремонтов',
        AppLang.uz => 'Ta’mirlash statistikasi',
        AppLang.en => 'Repair statistics',
      };
  String get last90Days => switch (lang) {
        AppLang.ru => 'За последние 90 дней',
        AppLang.uz => 'So‘nggi 90 kun',
        AppLang.en => 'Last 90 days',
      };
  String get openKpi => switch (lang) {
        AppLang.ru => 'Открыто',
        AppLang.uz => 'Ochiq',
        AppLang.en => 'Open',
      };
  String get fixedKpi => switch (lang) {
        AppLang.ru => 'Исправлено',
        AppLang.uz => 'Tuzatildi',
        AppLang.en => 'Fixed',
      };
  String get medianTimeKpi => switch (lang) {
        AppLang.ru => 'Среднее время',
        AppLang.uz => 'O‘rtacha vaqt',
        AppLang.en => 'Median time',
      };
  String get overdueKpi => switch (lang) {
        AppLang.ru => 'Просрочено',
        AppLang.uz => 'Muddati o‘tgan',
        AppLang.en => 'Overdue',
      };
  String get byCategory => switch (lang) {
        AppLang.ru => 'По категориям',
        AppLang.uz => 'Kategoriyalar bo‘yicha',
        AppLang.en => 'By category',
      };
  String get recurringLocations => switch (lang) {
        AppLang.ru => 'Повторяющиеся места (зоны 120 м)',
        AppLang.uz => 'Takroriy joylar (120 m hududlar)',
        AppLang.en => 'Recurring locations (120 m cells)',
      };
  String get noRecurringClusters => switch (lang) {
        AppLang.ru => 'Повторяющихся очагов пока нет.',
        AppLang.uz => 'Hozircha takroriy nuqtalar yo‘q.',
        AppLang.en => 'No recurring clusters yet.',
      };

  // Account
  String get accountTitle => switch (lang) {
        AppLang.ru => 'Профиль',
        AppLang.uz => 'Profil',
        AppLang.en => 'Account',
      };
  String get signInTitle => switch (lang) {
        AppLang.ru => 'Вход',
        AppLang.uz => 'Kirish',
        AppLang.en => 'Sign in',
      };
  String get signOutBtn => switch (lang) {
        AppLang.ru => 'Выйти',
        AppLang.uz => 'Chiqish',
        AppLang.en => 'Sign out',
      };
  String get contactPrivateSub => switch (lang) {
        AppLang.ru => 'Ваши контактные данные остаются приватными.',
        AppLang.uz => 'Aloqa ma’lumotlaringiz maxfiy saqlanadi.',
        AppLang.en => 'Your contact details stay private.',
      };
  String get continueWithGoogle => switch (lang) {
        AppLang.ru => 'Войти через Google',
        AppLang.uz => 'Google orqali kirish',
        AppLang.en => 'Continue with Google',
      };
  String get nameLabel => switch (lang) {
        AppLang.ru => 'Имя',
        AppLang.uz => 'Ism',
        AppLang.en => 'Name',
      };
  String get emailLabel => switch (lang) {
        AppLang.ru => 'Эл. почта',
        AppLang.uz => 'Elektron pochta',
        AppLang.en => 'Email',
      };
  String get passwordLabel => switch (lang) {
        AppLang.ru => 'Пароль',
        AppLang.uz => 'Parol',
        AppLang.en => 'Password',
      };
  String get createAccountBtn => switch (lang) {
        AppLang.ru => 'Создать аккаунт',
        AppLang.uz => 'Hisob yaratish',
        AppLang.en => 'Create account',
      };
  String get signInEmailBtn => switch (lang) {
        AppLang.ru => 'Войти по почте',
        AppLang.uz => 'Pochta orqali kirish',
        AppLang.en => 'Sign in with Email',
      };
  String get haveAccountPrompt => switch (lang) {
        AppLang.ru => 'Уже есть аккаунт? Войти',
        AppLang.uz => 'Hisobingiz bormi? Kirish',
        AppLang.en => 'Already have an account? Sign in',
      };
  String get newHerePrompt => switch (lang) {
        AppLang.ru => 'Впервые здесь? Создать аккаунт',
        AppLang.uz => 'Yangi foydalanuvchimisiz? Hisob yaratish',
        AppLang.en => 'New here? Create an account',
      };
  String myReportsTitle(int count) => switch (lang) {
        AppLang.ru => 'Мои заявки ($count)',
        AppLang.uz => 'Mening murojaatlarim ($count)',
        AppLang.en => 'My reports ($count)',
      };
  String get myReportsEmpty => switch (lang) {
        AppLang.ru => 'Здесь появятся ваши заявки, подтверждения и подписки.',
        AppLang.uz => 'Siz yuborgan, tasdiqlagan yoki kuzatayotgan murojaatlar shu yerda ko‘rinadi.',
        AppLang.en => 'Reports you submit, confirm, or follow appear here.',
      };
  String get appearanceLanguageTitle => switch (lang) {
        AppLang.ru => 'Оформление и язык',
        AppLang.uz => 'Ko‘rinish va til',
        AppLang.en => 'Appearance & Language',
      };

  // Staff
  String get searchRefOrStreet => switch (lang) {
        AppLang.ru => 'Поиск по номеру или улице',
        AppLang.uz => 'Raqam yoki ko‘cha bo‘yicha qidirish',
        AppLang.en => 'Search ref or street',
      };
  String get roleLabel => switch (lang) {
        AppLang.ru => 'Роль',
        AppLang.uz => 'Rol',
        AppLang.en => 'Role',
      };

  String categoryName(IssueCategory c) {
    return switch ((c, lang)) {
      (IssueCategory.pothole, AppLang.ru) => 'Яма',
      (IssueCategory.pothole, AppLang.uz) => 'Chuqur',
      (IssueCategory.pothole, AppLang.en) => 'Pothole',
      (IssueCategory.streetlight, AppLang.ru) => 'Фонарь',
      (IssueCategory.streetlight, AppLang.uz) => 'Chiroq',
      (IssueCategory.streetlight, AppLang.en) => 'Streetlight',
      (IssueCategory.bin, AppLang.ru) => 'Мусор',
      (IssueCategory.bin, AppLang.uz) => 'Chiqindi',
      (IssueCategory.bin, AppLang.en) => 'Overflowing bin',
      (IssueCategory.waterLeak, AppLang.ru) => 'Утечка воды',
      (IssueCategory.waterLeak, AppLang.uz) => 'Suv sizishi',
      (IssueCategory.waterLeak, AppLang.en) => 'Water leak',
      (IssueCategory.sidewalk, AppLang.ru) => 'Тротуар',
      (IssueCategory.sidewalk, AppLang.uz) => 'Piyodalar yo‘li',
      (IssueCategory.sidewalk, AppLang.en) => 'Sidewalk',
      (IssueCategory.crossing, AppLang.ru) => 'Переход',
      (IssueCategory.crossing, AppLang.uz) => 'O‘tish joyi',
      (IssueCategory.crossing, AppLang.en) => 'Unsafe crossing',
    };
  }

  String statusName(IssueStatus s) {
    return switch ((s.publicCode, lang)) {
      ('REPORTED', AppLang.ru) => 'Подано',
      ('REPORTED', AppLang.uz) => 'Yuborildi',
      ('REPORTED', _) => 'Reported',
      ('VERIFIED', AppLang.ru) => 'Проверено',
      ('VERIFIED', AppLang.uz) => 'Tasdiqlandi',
      ('VERIFIED', _) => 'Verified',
      ('ASSIGNED', AppLang.ru) => 'В работе',
      ('ASSIGNED', AppLang.uz) => 'Brigadada',
      ('ASSIGNED', _) => 'Assigned',
      ('FIXED', AppLang.ru) => 'Исправлено',
      ('FIXED', AppLang.uz) => 'Tuzatildi',
      ('FIXED', _) => 'Fixed',
      ('REJECTED', AppLang.ru) => 'Отклонено',
      ('REJECTED', AppLang.uz) => 'Rad etildi',
      ('REJECTED', _) => 'Rejected',
      _ => s.code,
    };
  }
}
