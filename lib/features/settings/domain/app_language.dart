class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
    this.subtitle,
  });

  final String code;
  final String englishName;
  final String nativeName;
  final String? subtitle;
}

const List<AppLanguage> kAppLanguages = <AppLanguage>[
  AppLanguage(
    code: 'auto',
    englishName: 'Auto select',
    nativeName: 'Auto select',
    subtitle: "Follow your phone's language",
  ),
  AppLanguage(code: 'en', englishName: 'English', nativeName: 'English'),
  AppLanguage(code: 'hi', englishName: 'Hindi', nativeName: 'हिन्दी'),
  AppLanguage(code: 'gu', englishName: 'Gujarati', nativeName: 'ગુજરાતી'),
  AppLanguage(code: 'mr', englishName: 'Marathi', nativeName: 'मराठी'),
  AppLanguage(code: 'bn', englishName: 'Bengali', nativeName: 'বাংলা'),
  AppLanguage(code: 'ta', englishName: 'Tamil', nativeName: 'தமிழ்'),
  AppLanguage(code: 'te', englishName: 'Telugu', nativeName: 'తెలుగు'),
  AppLanguage(code: 'es', englishName: 'Spanish', nativeName: 'Español'),
  AppLanguage(code: 'fr', englishName: 'French', nativeName: 'Français'),
  AppLanguage(code: 'de', englishName: 'German', nativeName: 'Deutsch'),
  AppLanguage(code: 'pt', englishName: 'Portuguese', nativeName: 'Português'),
  AppLanguage(code: 'ar', englishName: 'Arabic', nativeName: 'العربية'),
  AppLanguage(code: 'ja', englishName: 'Japanese', nativeName: '日本語'),
];

List<AppLanguage> searchAppLanguages(String query) {
  final String q = query.trim().toLowerCase();
  if (q.isEmpty) return kAppLanguages;
  return kAppLanguages.where((AppLanguage lang) {
    return lang.englishName.toLowerCase().contains(q) ||
        lang.nativeName.toLowerCase().contains(q);
  }).toList();
}
