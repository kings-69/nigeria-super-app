class LocalizationService {
  static String _currentLanguage = 'en';

  static String get currentLanguage => _currentLanguage;

  static void setLanguage(String languageCode) {
    _currentLanguage = languageCode;
  }

  static final Map<String, Map<String, String>> _translations = {
    'en': {
      'welcome_back': 'Welcome back',
      'enter_phone': 'Enter your phone number to continue',
      'phone_number': 'Phone Number',
      'continue': 'Continue',
      'send_otp': 'Send OTP',
      'verify_otp': 'Verify OTP',
      'create_account': 'Create Account',
      'full_name': 'Full Name',
      'email': 'Email (optional)',
      'pickup': 'Pickup',
      'destination': 'Destination',
      'where_to': 'Where to?',
      'find_ride': 'Find a Ride',
      'car': 'Car',
      'bike': 'Bike',
      'keke': 'Keke',
      'flat_rate': 'Flat rate',
      'no_surge': 'No surge pricing',
      'trip_history': 'Trip History',
      'wallet': 'Wallet',
      'profile': 'Profile',
    },
    'yo': {
      // Yoruba
      'welcome_back': 'Kaabo pada',
      'enter_phone': 'Tẹ nọmba foonu rẹ sii',
      'phone_number': 'Nọmba Foonu',
      'continue': 'Tẹsiwaju',
      'send_otp': 'Fi OTP ranṣẹ',
      'verify_otp': 'Ṣayẹwo OTP',
      'create_account': 'Ṣẹda Akọọlẹ',
      'full_name': 'Orukọ Kikun',
      'email': 'Imeeli',
      'pickup': 'Ibi Gbigbe',
      'destination': 'Ibi Ajo',
      'where_to': 'Nibo ni o nlo?',
      'find_ride': 'Wa Ọkọ',
      'car': 'Ọkọ Ayọkẹlẹ',
      'bike': 'Kẹkẹ Alupupu',
      'keke': 'Kẹkẹ Marwa',
      'flat_rate': 'Idiyele Deede',
      'no_surge': 'Ko si idiyele afikun',
      'trip_history': 'Itan Irin-ajo',
      'wallet': 'Apo Owo',
      'profile': 'Profaili',
    },
    'ha': {
      // Hausa
      'welcome_back': 'Barka da dawowa',
      'enter_phone': 'Shigar da lambar wayar ku',
      'phone_number': 'Lambar Waya',
      'continue': 'Ci gaba',
      'send_otp': 'Aika OTP',
      'verify_otp': 'Tabbatar da OTP',
      'create_account': 'Ƙirƙiri Asusun',
      'full_name': 'Cikakken Suna',
      'email': 'Imel',
      'pickup': 'Wurin Ɗauka',
      'destination': 'Inda Zaka',
      'where_to': 'Ina zaka?',
      'find_ride': 'Nemo Mota',
      'car': 'Mota',
      'bike': 'Babur',
      'keke': 'Keke Napep',
      'flat_rate': 'Farashin Daidai',
      'no_surge': 'Babu ƙarin farashi',
      'trip_history': 'Tarihin Tafiya',
      'wallet': 'Walat',
      'profile': 'Bayanan Sirri',
    },
    'ig': {
      // Igbo
      'welcome_back': 'Nnọọ ọzọ',
      'enter_phone': 'Tinye nọmba ekwentị gị',
      'phone_number': 'Nọmba Ekwentị',
      'continue': 'Gaa n\'ihu',
      'send_otp': 'Zipu OTP',
      'verify_otp': 'Nyochaa OTP',
      'create_account': 'Mepụta Akaụntụ',
      'full_name': 'Aha Zuru Ezu',
      'email': 'Ozi-e',
      'pickup': 'Ebe Mburu',
      'destination': 'Ebe Ị Na-aga',
      'where_to': 'Ebee ka ị na-aga?',
      'find_ride': 'Chọta Ụgbọala',
      'car': 'Ụgbọala',
      'bike': 'Ọgba Tum Tum',
      'keke': 'Keke',
      'flat_rate': 'Ọnụ Ahịa Kwụsiri Ike',
      'no_surge': 'Enweghị mmụba ọnụ ahịa',
      'trip_history': 'Akụkọ Njem',
      'wallet': 'Obere Akpa',
      'profile': 'Profaịlụ',
    },
  };

  static String translate(String key) {
    return _translations[_currentLanguage]?[key] ?? key;
  }

  static String t(String key) => translate(key);
}
