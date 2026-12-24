class SupportedLanguage {
  final String name;
  final String nativeName;
  final String code;

  const SupportedLanguage({
    required this.name,
    required this.nativeName,
    required this.code,
  });
}

class AppLanguages {
  static const List<SupportedLanguage> languages = [
    SupportedLanguage(name: 'English', nativeName: 'English', code: 'en'),
    SupportedLanguage(name: 'Hindi', nativeName: 'हिन्दी', code: 'hi'),
    SupportedLanguage(name: 'Bengali', nativeName: 'বাংলা', code: 'bn'),
    SupportedLanguage(name: 'Tamil', nativeName: 'தமிழ்', code: 'ta'),
    SupportedLanguage(name: 'Telugu', nativeName: 'తెలుగు', code: 'te'),
    SupportedLanguage(name: 'Marathi', nativeName: 'मराठी', code: 'mr'),
    SupportedLanguage(name: 'Gujarati', nativeName: 'ગુજરાતી', code: 'gu'),
    SupportedLanguage(name: 'Kannada', nativeName: 'கன்னட', code: 'kn'),
    SupportedLanguage(name: 'Malayalam', nativeName: 'മലയാളം', code: 'ml'),
    SupportedLanguage(name: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ', code: 'pa'),
    SupportedLanguage(name: 'Odia', nativeName: 'ଓଡ଼ିଆ', code: 'or'),
    SupportedLanguage(name: 'Assamese', nativeName: 'অসমীয়া', code: 'as'),
    SupportedLanguage(name: 'Maithili', nativeName: 'मैथिली', code: 'mai'),
    SupportedLanguage(name: 'Santali', nativeName: 'সাঁওতালি', code: 'sat'),
    SupportedLanguage(name: 'Kashmiri', nativeName: 'کأشُر', code: 'ks'),
    SupportedLanguage(name: 'Nepali', nativeName: 'नेपाली', code: 'ne'),
    SupportedLanguage(name: 'Konkani', nativeName: 'कोंकणी', code: 'kok'),
    SupportedLanguage(name: 'Dogri', nativeName: 'डोगरी', code: 'doi'),
    SupportedLanguage(name: 'Sindhi', nativeName: 'سنڌي', code: 'sd'),
    SupportedLanguage(name: 'Sanskrit', nativeName: 'संस्कृतम्', code: 'sa'),
    SupportedLanguage(name: 'Bodo', nativeName: 'बर\'', code: 'brx'),
    SupportedLanguage(name: 'Manipuri', nativeName: 'মৈতৈলোন্', code: 'mni'),
    SupportedLanguage(name: 'Urdu', nativeName: 'اُردُو', code: 'ur'),
  ];
}
