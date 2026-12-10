import 'app_storage.dart';

class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  bool get isArabic => language == AppLanguage.arabic;

  String get appName => _value('Zakerni Shukran', 'ذكّرني شكرًا');
  String get greeting => _value('Assalamu alaikum', 'السلام عليكم');
  String get dailyReading => _value('Daily reading', 'القراءة اليومية');
  String get pagesToday => _value('pages read today', 'صفحات قُرئت اليوم');
  String get goalPrompt => _value(
    'How many pages can you read a day?',
    'كم صفحة تستطيع قراءتها يوميًا؟',
  );
  String get continueReading => _value('Continue reading', 'متابعة القراءة');
  String get quran => _value('Quran', 'القرآن الكريم');
  String get telawa => _value('Telawa', 'التلاوة');
  String get tafseer => _value('Tafseer', 'التفسير');
  String get surahs => _value('Surahs', 'السور');
  String get page => _value('Page', 'صفحة');
  String get next => _value('Next', 'التالي');
  String get previous => _value('Previous', 'السابق');
  String get showTranslation => _value('Translation', 'الترجمة');
  String get hideTranslation => _value('Hide translation', 'إخفاء الترجمة');
  String get settings => _value('Settings', 'الإعدادات');
  String get languageLabel => _value('Language', 'اللغة');
  String get darkMode => _value('Dark mode', 'الوضع الداكن');
  String get continuousScroll =>
      _value('Continuous vertical scrolling', 'التمرير العمودي المتواصل');
  String get dailyGoal => _value('Daily reading goal', 'هدف القراءة اليومي');
  String get save => _value('Save', 'حفظ');
  String get english => _value('English', 'الإنجليزية');
  String get arabic => _value('Arabic', 'العربية');
  String get meccan => _value('Meccan', 'مكية');
  String get medinan => _value('Medinan', 'مدنية');
  String get verses => _value('verses', 'آيات');
  String get comingSoon => _value('Coming soon', 'قريبًا');
  String get telawaInfo => _value(
    'Recitation playback will be added in a later update.',
    'سيتم إضافة تشغيل التلاوات في تحديث لاحق.',
  );
  String get tafseerInfo => _value(
    'A trusted, sourced Tafseer collection will be added here.',
    'ستُضاف هنا مجموعة تفسير موثوقة وموثقة المصدر.',
  );
  String get chooseLanguage => _value('Choose your language', 'اختر لغتك');
  String get loading => _value('Loading Quran…', 'جارٍ تحميل القرآن…');
  String get errorTitle =>
      _value('Unable to load the app', 'تعذر تحميل التطبيق');
  String get retry => _value('Try again', 'حاول مرة أخرى');
  String get goalComplete => _value('Daily goal reached', 'تم تحقيق هدف اليوم');

  String _value(String english, String arabic) => isArabic ? arabic : english;
}
