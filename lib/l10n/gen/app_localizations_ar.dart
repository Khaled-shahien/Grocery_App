// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'متجر البقالة';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get ok => 'حسنًا';

  @override
  String get undo => 'تراجع';

  @override
  String get close => 'إغلاق';

  @override
  String get save => 'حفظ';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get back => 'رجوع';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get offlineBanner => 'أنت غير متصل بالإنترنت.';

  @override
  String get offlineBannerSaved =>
      'أنت غير متصل بالإنترنت. قد تكون الأسعار تغيّرت منذ آخر تحديث.';

  @override
  String get refreshFailed => 'تعذّر تحديث المنتجات. ما تراه الآن من آخر مرة.';

  @override
  String get errorNetwork =>
      'لا يوجد اتصال بالإنترنت. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get errorTimeout => 'استغرق الطلب وقتًا طويلًا. حاول مرة أخرى.';

  @override
  String get errorServer => 'حدث خطأ من جانبنا. حاول مرة أخرى لاحقًا.';

  @override
  String get errorPermission =>
      'ليس لديك صلاحية للقيام بذلك. يُرجى تسجيل الدخول مرة أخرى.';

  @override
  String get errorNotFound => 'لم نتمكن من العثور على ما تبحث عنه.';

  @override
  String get errorUnknown => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get authErrorInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authErrorEmailInUse =>
      'يوجد حساب مسجّل بهذا البريد الإلكتروني بالفعل.';

  @override
  String get authErrorInvalidEmail => 'عنوان البريد الإلكتروني غير صالح.';

  @override
  String get authErrorWeakPassword => 'كلمة المرور ضعيفة جدًا.';

  @override
  String get authErrorUserDisabled =>
      'تم تعطيل هذا الحساب. يُرجى التواصل مع الدعم.';

  @override
  String get authErrorTooManyRequests =>
      'محاولات كثيرة جدًا. انتظر بضع دقائق ثم حاول مرة أخرى.';

  @override
  String get authErrorOperationNotAllowed =>
      'تسجيل الدخول بالبريد الإلكتروني غير متاح حاليًا.';

  @override
  String get authErrorRequiresRecentLogin =>
      'لأمانك، أكّد كلمة المرور ثم حاول مرة أخرى.';

  @override
  String get authErrorSessionExpired =>
      'انتهت جلستك. يُرجى تسجيل الدخول مرة أخرى.';

  @override
  String get validationEmailRequired => 'أدخل بريدك الإلكتروني.';

  @override
  String get validationEmailInvalid => 'أدخل بريدًا إلكترونيًا صالحًا.';

  @override
  String get validationPasswordRequired => 'أدخل كلمة المرور.';

  @override
  String get validationPasswordTooShort => 'استخدم 8 أحرف على الأقل.';

  @override
  String get validationPasswordWeak =>
      'استخدم حرفًا واحدًا ورقمًا واحدًا على الأقل.';

  @override
  String get validationFirstNameRequired => 'أدخل اسمك الأول.';

  @override
  String get validationLastNameRequired => 'أدخل اسم العائلة.';

  @override
  String get validationNameTooLong => 'استخدم 50 حرفًا أو أقل.';

  @override
  String get signInTitle => 'مرحبًا بعودتك';

  @override
  String get signInSubtitle => 'سلتك ومفضلتك على كل هواتفك.';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get signInButton => 'تسجيل الدخول';

  @override
  String get noAccountPrompt => 'ليس لديك حساب؟';

  @override
  String get createAccountLink => 'إنشاء حساب';

  @override
  String get signUpTitle => 'أنشئ حسابك';

  @override
  String get signUpSubtitle => 'سلتك ومفضلتك على كل هواتفك.';

  @override
  String get firstNameLabel => 'الاسم الأول';

  @override
  String get lastNameLabel => 'اسم العائلة';

  @override
  String get passwordHelper => '8 أحرف على الأقل، وتتضمن حرفًا ورقمًا.';

  @override
  String get signUpButton => 'إنشاء حساب';

  @override
  String get haveAccountPrompt => 'لديك حساب بالفعل؟';

  @override
  String get signInLink => 'تسجيل الدخول';

  @override
  String get continueAsGuest => 'المتابعة بدون حساب';

  @override
  String get forgotPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get forgotPasswordBody =>
      'أدخل البريد الإلكتروني الذي سجّلت به وسنرسل لك رابطًا لإعادة تعيين كلمة المرور.';

  @override
  String get sendResetLink => 'إرسال الرابط';

  @override
  String resetLinkSent(String email) {
    return 'إذا كان هناك حساب مرتبط بـ $email فسيصلك رابط إعادة التعيين قريبًا. تحقّق من بريدك.';
  }

  @override
  String get backToSignIn => 'العودة لتسجيل الدخول';

  @override
  String welcomeTitle(String name) {
    return 'أهلًا بك يا $name!';
  }

  @override
  String welcomeBody(String email) {
    return 'حسابك جاهز. أرسلنا رابط التفعيل إلى $email.';
  }

  @override
  String get startShopping => 'ابدأ التسوق';

  @override
  String get onboardingSkip => 'تخطٍّ';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingHaveAccount => 'لديّ حساب';

  @override
  String get onboarding1Title => 'كل ما يحتاجه مطبخك';

  @override
  String get onboarding1Body =>
      'فواكه وخضروات وألبان وخبز والمزيد، وسعر كل منتج أمامك.';

  @override
  String get onboarding2Title => 'قائمة مرتبة حسب الأقسام';

  @override
  String get onboarding2Body =>
      'أضف ما تحتاجه، ثم ضع علامة عليه وأنت تتسوق. لا تحتاج إلى حساب.';

  @override
  String onboardingPageLabel(int current, int total) {
    return 'الصفحة $current من $total';
  }

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navCategories => 'الأقسام';

  @override
  String get navFavorites => 'المفضلة';

  @override
  String get navCart => 'السلة';

  @override
  String get navProfile => 'حسابي';

  @override
  String get greetingMorning => 'صباح الخير';

  @override
  String get greetingAfternoon => 'مساء الخير';

  @override
  String get greetingEvening => 'مساء الخير';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting يا $name';
  }

  @override
  String get searchHint => 'ابحث عن المنتجات';

  @override
  String get categoriesTitle => 'الأقسام';

  @override
  String get trendingDealsTitle => 'العروض الرائجة';

  @override
  String get topRatedTitle => 'الأعلى تقييمًا';

  @override
  String get yourListTitle => 'قائمة التسوق';

  @override
  String yourListSummary(String items, String total) {
    return '$items · $total';
  }

  @override
  String get dealsLoadError => 'تعذّر تحميل العروض.';

  @override
  String productCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منتج',
      many: '$count منتجًا',
      few: '$count منتجات',
      two: 'منتجان',
      one: 'منتج واحد',
      zero: 'لا توجد منتجات',
    );
    return '$_temp0';
  }

  @override
  String get categoryFruits => 'فواكه';

  @override
  String get categoryVegetables => 'خضروات';

  @override
  String get categoryMushroom => 'مشروم';

  @override
  String get categoryDairy => 'ألبان';

  @override
  String get categoryOats => 'شوفان';

  @override
  String get categoryBread => 'خبز';

  @override
  String get categoryRice => 'أرز';

  @override
  String get categoryEgg => 'بيض';

  @override
  String get categoryOther => 'أخرى';

  @override
  String get categoryEmpty => 'لا توجد منتجات في هذا القسم بعد.';

  @override
  String get searchTitle => 'بحث';

  @override
  String get searchPrompt => 'ابحث في جميع المنتجات.';

  @override
  String searchNoResults(String query) {
    return 'لا توجد منتجات تطابق \"$query\".';
  }

  @override
  String get searchShowAll => 'عرض كل المنتجات';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get sortLabel => 'ترتيب';

  @override
  String get sortRelevance => 'المقترح';

  @override
  String get sortPriceLowHigh => 'السعر: من الأقل للأعلى';

  @override
  String get sortPriceHighLow => 'السعر: من الأعلى للأقل';

  @override
  String get sortRating => 'الأعلى تقييمًا';

  @override
  String get sortDiscount => 'أكبر خصم';

  @override
  String get filterAll => 'الكل';

  @override
  String get addToCart => 'أضف إلى السلة';

  @override
  String get add => 'أضف';

  @override
  String addToCartSemantic(String name) {
    return 'أضف $name إلى السلة';
  }

  @override
  String addToFavorites(String name) {
    return 'أضف $name إلى المفضلة';
  }

  @override
  String removeFromFavorites(String name) {
    return 'إزالة $name من المفضلة';
  }

  @override
  String ratingLabel(String rating) {
    return 'التقييم $rating من 5';
  }

  @override
  String discountBadge(int percent) {
    return 'خصم $percent٪';
  }

  @override
  String priceWas(String price) {
    return 'كان $price';
  }

  @override
  String perUnit(String unit) {
    return 'لكل $unit';
  }

  @override
  String get unitKg => 'كجم';

  @override
  String get cartTitle => 'سلتي';

  @override
  String get cartEmptyTitle => 'سلتك فارغة';

  @override
  String get cartEmptyBody => 'أضف ما تحتاجه لتتكوّن قائمة تسوقك هنا.';

  @override
  String get browseProducts => 'تصفّح المنتجات';

  @override
  String get total => 'الإجمالي';

  @override
  String cartPicked(int picked, int total) {
    return 'تم أخذ $picked من $total';
  }

  @override
  String get cartAllPicked => 'أخذت كل ما في القائمة';

  @override
  String get cartInBasket => 'تم أخذها';

  @override
  String tickItem(String name) {
    return '$name، لم يؤخذ بعد';
  }

  @override
  String untickItem(String name) {
    return '$name، تم أخذه';
  }

  @override
  String get cartFinish => 'إنهاء التسوق';

  @override
  String cartFinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إزالة $count منتج',
      many: 'تمت إزالة $count منتجًا',
      few: 'تمت إزالة $count منتجات',
      two: 'تمت إزالة منتجين',
      one: 'تمت إزالة منتج واحد',
    );
    return '$_temp0';
  }

  @override
  String get shareList => 'مشاركة القائمة';

  @override
  String shareListLine(String name, int quantity) {
    return '$name × $quantity';
  }

  @override
  String shareListTotal(String total) {
    return 'الإجمالي: حوالي $total';
  }

  @override
  String priceWentUp(String price) {
    return 'كان $price عندما أضفته';
  }

  @override
  String removedFromCart(String name) {
    return 'تمت إزالة $name من السلة';
  }

  @override
  String removeItem(String name) {
    return 'إزالة $name';
  }

  @override
  String increaseQuantity(String name) {
    return 'زيادة كمية $name';
  }

  @override
  String decreaseQuantity(String name) {
    return 'تقليل كمية $name';
  }

  @override
  String quantityLabel(int count) {
    return 'الكمية $count';
  }

  @override
  String maxQuantityReached(int max) {
    return 'يمكنك إضافة $max قطعة كحد أقصى من هذا المنتج.';
  }

  @override
  String get cartSyncError => 'تعذّر تحديث سلتك. حاول مرة أخرى.';

  @override
  String get cartLoadError => 'لم تُحمَّل سلتك بعد. حاول مرة أخرى.';

  @override
  String get cartMovedToAccount => 'سلتك محفوظة الآن في حسابك.';

  @override
  String get pricesDisclaimer =>
      'الأسعار استرشادية وقد تتغير. الطلب عبر الإنترنت غير متاح بعد.';

  @override
  String get favoritesTitle => 'المفضلة';

  @override
  String get favoritesEmptyTitle => 'لا توجد منتجات مفضلة بعد';

  @override
  String get favoritesEmptyBody => 'اضغط على القلب في أي منتج لحفظه هنا.';

  @override
  String removedFromFavorites(String name) {
    return 'تمت إزالة $name من المفضلة';
  }

  @override
  String get favoritesSyncError => 'تعذّر تحديث المفضلة. حاول مرة أخرى.';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get guestTitle => 'أنت تتسوق بدون حساب';

  @override
  String get guestBody =>
      'سلتك ومفضلتك على هذا الهاتف فقط. مع حساب ستجدها على أي هاتف تسجّل الدخول منه.';

  @override
  String get emailVerified => 'البريد الإلكتروني مُفعّل';

  @override
  String get emailNotVerified => 'البريد الإلكتروني غير مُفعّل';

  @override
  String get resendVerification => 'إعادة إرسال الرابط';

  @override
  String get refreshVerification => 'لقد فعّلته';

  @override
  String get stillNotVerified =>
      'لم يُفعَّل بعد. افتح الرابط الموجود في الرسالة أولًا.';

  @override
  String verificationSent(String email) {
    return 'تم إرسال رسالة التفعيل إلى $email.';
  }

  @override
  String get editName => 'تعديل الاسم';

  @override
  String get nameUpdated => 'تم تحديث الاسم';

  @override
  String get settingsSection => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get languageSystem => 'حسب لغة الجهاز';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get theme => 'المظهر';

  @override
  String get themeSystem => 'حسب الجهاز';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get analyticsConsentTitle => 'مشاركة بيانات الاستخدام والأعطال';

  @override
  String get analyticsConsentSubtitle =>
      'يساعدنا على إصلاح المشكلات وتحسين التطبيق. لا تتم مشاركة اسمك أو بريدك الإلكتروني أبدًا.';

  @override
  String get aboutSection => 'حول التطبيق';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get aboutApp => 'عن التطبيق';

  @override
  String appVersion(String version, String build) {
    return 'الإصدار $version ($build)';
  }

  @override
  String get contactSupport => 'تواصل مع الدعم';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutConfirmTitle => 'تسجيل الخروج؟';

  @override
  String get signOutConfirmBody =>
      'ستبقى سلتك ومفضلتك في حسابك، وسيبدأ هذا الهاتف بسلة فارغة.';

  @override
  String get accountSection => 'الحساب';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'حذف حسابك؟';

  @override
  String get deleteAccountBody =>
      'سيؤدي هذا إلى حذف ملفك الشخصي وسلتك ومفضلتك نهائيًا، ولا يمكن التراجع عنه. أدخل كلمة المرور للتأكيد.';

  @override
  String get deleteAccountConfirm => 'حذف نهائي';

  @override
  String get accountDeleted => 'تم حذف حسابك.';

  @override
  String get consentTitle => 'ساعدنا على التحسين';

  @override
  String get consentBody =>
      'هل تسمح لنا بجمع إحصاءات استخدام وتقارير أعطال مجهولة الهوية؟ يمكنك تغيير ذلك في أي وقت من صفحة حسابي.';

  @override
  String get consentAllow => 'السماح';

  @override
  String get consentDeny => 'ليس الآن';

  @override
  String get privacyPolicyBody =>
      'يحترم متجر البقالة (\"نحن\") خصوصيتك.\n\nما الذي نجمعه\n• بيانات الحساب التي تقدّمها: الاسم الأول واسم العائلة والبريد الإلكتروني.\n• سلتك ومنتجاتك المفضلة، لتكون متاحة على أي جهاز تسجّل الدخول منه.\n• بدون حساب تبقى سلتك ومفضلتك على هذا الهاتف فقط.\n• فقط إذا سمحت بذلك: إحصاءات استخدام وتقارير أعطال مجهولة الهوية لإصلاح المشكلات وتحسين التطبيق.\n\nكيف نخزّنها\nتُخزَّن بياناتك لدى Google Firebase (المصادقة وCloud Firestore) ولا يمكن الوصول إليها إلا من حسابك. ويتم تشفير الاتصال باستخدام HTTPS.\n\nما الذي لا نفعله\nلا نبيع بياناتك ولا نشاركها مع المعلنين. لا يحتوي التطبيق على إعلانات أو عمليات دفع.\n\nخياراتك\n• يمكنك تشغيل مشاركة بيانات الاستخدام والأعطال أو إيقافها في أي وقت من حسابي ← الإعدادات.\n• يمكنك حذف حسابك وجميع بياناته في أي وقت من حسابي ← حذف الحساب.\n\nالتواصل\nلأي استفسار عن الخصوصية، استخدم خيار التواصل في صفحة عن التطبيق.';

  @override
  String get updateRequiredTitle => 'تحديث مطلوب';

  @override
  String get updateRequiredBody =>
      'هذا الإصدار لم يعد مدعومًا. يُرجى التحديث للمتابعة.';

  @override
  String get updateNow => 'حدّث الآن';

  @override
  String get maintenanceTitle => 'سنعود قريبًا';

  @override
  String get maintenanceBody => 'التطبيق قيد الصيانة. حاول مرة أخرى بعد قليل.';

  @override
  String cartWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count منتج اخترته قبل تسجيل الدخول لم يصل إلى حسابك بعد. هو محفوظ على هذا الهاتف.',
      many:
          '$count منتجًا اخترته قبل تسجيل الدخول لم يصل إلى حسابك بعد. هو محفوظ على هذا الهاتف.',
      few:
          '$count منتجات اخترتها قبل تسجيل الدخول لم تصل إلى حسابك بعد. هي محفوظة على هذا الهاتف.',
      two:
          'منتجان اخترتهما قبل تسجيل الدخول لم يصلا إلى حسابك بعد. هما محفوظان على هذا الهاتف.',
      one:
          'منتج واحد اخترته قبل تسجيل الدخول لم يصل إلى حسابك بعد. هو محفوظ على هذا الهاتف.',
    );
    return '$_temp0';
  }
}
