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

  String get emergencyBanner => switch (lang) {
        AppLang.ru => 'Экстренная ситуация? Звоните 112 или 101.',
        AppLang.uz => 'Favqulodda holatmi? Darhol 112 yoki 101 ga qo‘ng‘iroq qiling.',
        AppLang.en => 'Emergency? Call 112 or 101 immediately.',
      };

  String get priorityQueue => switch (lang) {
        AppLang.ru => 'Приоритетные заявки',
        AppLang.uz => 'Ustuvor murojaatlar',
        AppLang.en => 'Priority queue',
      };

  String get allCategories => switch (lang) {
        AppLang.ru => 'Все',
        AppLang.uz => 'Barchasi',
        AppLang.en => 'All',
      };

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

  String get insidePilot => switch (lang) {
        AppLang.ru => 'В границах Юнусабада',
        AppLang.uz => 'Yunusobod hududi ichida',
        AppLang.en => 'Inside Yunusobod',
      };

  String get outsidePilot => switch (lang) {
        AppLang.ru => 'Переместите точку в границы Юнусабада.',
        AppLang.uz => 'Belgi Yunusobod hududi ichida bo‘lishi kerak.',
        AppLang.en => 'Move the pin inside Yunusobod.',
      };

  String get confirmBtn => switch (lang) {
        AppLang.ru => 'Подтвердить (+1)',
        AppLang.uz => 'Tasdiqlash (+1)',
        AppLang.en => 'Confirm (+1)',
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
