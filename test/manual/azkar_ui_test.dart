import 'package:azkar_app/core/constants/app_constants.dart';
import 'package:azkar_app/core/error/failures.dart';
import 'package:azkar_app/core/providers/notification_provider.dart';
import 'package:azkar_app/core/providers/theme_provider.dart';
import 'package:azkar_app/core/services/prayer_times_service.dart';
import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/features/azkar/domain/entities/zekr_entity.dart';
import 'package:azkar_app/features/azkar/domain/repositories/azkar_repository.dart';
import 'package:azkar_app/features/azkar/domain/usecases/delete_custom_azkar_usecase.dart';
import 'package:azkar_app/features/azkar/domain/usecases/get_azkar_usecase.dart';
import 'package:azkar_app/features/azkar/domain/usecases/get_custom_azkar_usecase.dart';
import 'package:azkar_app/features/azkar/domain/usecases/save_custom_azkar_usecase.dart';
import 'package:azkar_app/features/azkar/domain/usecases/update_custom_azkar_usecase.dart';
import 'package:azkar_app/features/azkar/presentation/pages/ad3ya_page.dart';
import 'package:azkar_app/features/azkar/presentation/pages/all_azkar_page.dart';
import 'package:azkar_app/features/azkar/presentation/pages/azkar_details_page.dart';
import 'package:azkar_app/features/azkar/presentation/pages/favorite_items_page.dart';
import 'package:azkar_app/features/azkar/presentation/providers/azkar_provider.dart';
import 'package:azkar_app/features/azkar/presentation/providers/favorites_provider.dart';
import 'package:azkar_app/features/azkar/presentation/providers/prayer_times_provider.dart';
import 'package:azkar_app/features/azkar/presentation/widgets/azkar_form_sheet.dart';
import 'package:azkar_app/features/azkar/presentation/widgets/azkar_grid_item.dart';
import 'package:azkar_app/features/azkar/presentation/widgets/city_picker_sheet.dart';
import 'package:azkar_app/features/azkar/presentation/widgets/day_zekr_widget.dart';
import 'package:azkar_app/features/azkar/presentation/widgets/zekr_counter_pill.dart';
import 'package:flutter_islamic_icons/flutter_islamic_icons.dart';
import 'package:azkar_app/features/names_of_allah/domain/entities/names_of_allah_entity.dart';
import 'package:azkar_app/features/names_of_allah/domain/repositories/names_of_allah_repository.dart';
import 'package:azkar_app/features/names_of_allah/domain/usecases/get_names_of_allah_usecase.dart';
import 'package:azkar_app/features/names_of_allah/presentation/pages/names_of_allah_page.dart';
import 'package:azkar_app/features/names_of_allah/presentation/providers/names_of_allah_provider.dart';
import 'package:azkar_app/features/names_of_allah/presentation/widgets/names_of_allah_card.dart';
import 'package:azkar_app/features/surah/domain/entities/surah_entity.dart';
import 'package:azkar_app/features/surah/domain/repositories/surah_repository.dart';
import 'package:azkar_app/features/surah/domain/usecases/get_surah_usecase.dart';
import 'package:azkar_app/features/surah/presentation/pages/surah_list_page.dart';
import 'package:azkar_app/features/surah/presentation/providers/surah_provider.dart';
import 'package:azkar_app/features/tasbeh/presentation/providers/tasbeh_provider.dart';
import 'package:azkar_app/features/widget_guide/presentation/widget_guide_page.dart';
import 'package:azkar_app/pages/home_page.dart';
import 'package:azkar_app/pages/splash_page.dart';
import 'package:azkar_app/widgets/component.dart';
import 'package:azkar_app/widgets/custom_text_field.dart';
import 'package:azkar_app/widgets/prayer_times_card.dart';
import 'package:azkar_app/widgets/search_bar_widget.dart';
import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _morning = 'أذكار الصباح';
const _custom = 'مذكراتي';
const _longZekr =
    'ذكر طويل جدا لاختبار التخطيط على الشاشات الضيقة ومقاس النص الكبير، '
    'ويجب أن يبقى النص داخل البطاقة دون أي تجاوز بصري أو انهيار في التخطيط';

class _FakeAzkarRepository implements AzkarRepository {
  _FakeAzkarRepository({
    this.assetAzkar = const [],
    List<ZekrEntity> customAzkar = const [],
  }) : customAzkar = List.of(customAzkar);

  final List<ZekrEntity> assetAzkar;
  final List<ZekrEntity> customAzkar;
  bool failDelete = false;

  @override
  Future<Either<Failure, List<ZekrEntity>>> getAzkar() async =>
      Right(List.of(assetAzkar));

  @override
  Future<Either<Failure, List<ZekrEntity>>> getCustomAzkar() async =>
      Right(List.of(customAzkar));

  @override
  Future<Either<Failure, Unit>> saveCustomAzkar(List<ZekrEntity> items) async {
    customAzkar.addAll(items);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, void>> deleteCustomCategory(
      String categoryName) async {
    if (failDelete) {
      return const Left(DatabaseFailure('delete failed'));
    }
    customAzkar.removeWhere((item) => item.category == categoryName);
    return const Right(null);
  }

  @override
  Future<Either<Failure, Unit>> updateCustomAzkarCategory(
    String oldCategory,
    List<ZekrEntity> items,
  ) async {
    customAzkar.removeWhere((item) => item.category == oldCategory);
    customAzkar.addAll(items);
    return const Right(unit);
  }
}

class _FakeNamesRepository implements NamesOfAllahRepository {
  _FakeNamesRepository([this.items = const []]);

  final List<NamesOfAllahEntity> items;

  @override
  Future<Either<Failure, List<NamesOfAllahEntity>>> getNamesOfAllah() async =>
      Right(items);
}

class _FakeSurahRepository implements SurahRepository {
  @override
  Future<Either<Failure, List<SurahEntity>>> getSurah() async =>
      const Right([]);
}

class _FakeNotificationProvider extends ChangeNotifier
    implements NotificationProvider {
  @override
  bool get areNotificationsEnabled => true;

  @override
  bool get isPrayerAdhanEnabled => true;

  @override
  bool get isMorningEveningAzkarEnabled => true;

  @override
  bool get isPeriodicAzkarEnabled => true;

  @override
  bool get isPreAdhanEnabled => true;

  @override
  bool get isQuranAfterSalahEnabled => true;

  @override
  bool get isProphetBlessingsEnabled => true;

  @override
  bool get isIslamicEventsEnabled => true;

  @override
  Future<String?> applyNotificationStates() async => null;

  @override
  Future<void> refreshNotifications() async {}

  @override
  TimeOfDay? azkarTime(String key) => null;

  @override
  Future<String?> setAzkarTime(String key, TimeOfDay? time) async => null;

  @override
  Future<String?> toggleAllNotifications(bool newValue) async => null;

  @override
  Future<void> toggleNotificationType(String key, bool value) async {}
}

class _AzkarHarness {
  _AzkarHarness({
    required this.repository,
    required this.azkar,
    required this.favorites,
    required this.prayer,
    required this.names,
    required this.surah,
    required this.theme,
    required this.preferences,
  });

  final _FakeAzkarRepository repository;
  final AzkarProvider azkar;
  final FavoritesProvider favorites;
  final PrayerTimesProvider prayer;
  final NamesOfAllahProvider names;
  final SurahProvider surah;
  final ThemeProvider theme;
  final SharedPreferences preferences;
}

Future<_AzkarHarness> _createHarness({
  List<ZekrEntity> assetAzkar = const [],
  List<ZekrEntity> customAzkar = const [],
  List<NamesOfAllahEntity> assetNames = const [],
  Map<String, Object> extraPreferences = const {},
}) async {
  final today = DateTime.now().toIso8601String().substring(0, 10);
  SharedPreferences.setMockInitialValues({
    WidgetGuidePage.seenPreferenceKey: true,
    PrefsKeys.latitude: 30.0444,
    PrefsKeys.longitude: 31.2357,
    PrefsKeys.cityTimezone: 'UTC',
    PrefsKeys.prayerTimeDate: today,
    ...extraPreferences,
  });
  final preferences = await SharedPreferences.getInstance();
  final repository = _FakeAzkarRepository(
    assetAzkar: assetAzkar,
    customAzkar: customAzkar,
  );
  final azkar = AzkarProvider(
    getAzkarUseCase: GetAzkarUseCase(azkarRepository: repository),
    getCustomAzkarUseCase: GetCustomAzkarUseCase(azkarRepository: repository),
    saveCustomAzkarUseCase: SaveCustomAzkarUseCase(azkarRepository: repository),
    deleteCustomAzkarUseCase:
        DeleteCustomAzkarUseCase(azkarRepository: repository),
    updateCustomAzkarUseCase:
        UpdateCustomAzkarUseCase(azkarRepository: repository),
  );
  final favorites = FavoritesProvider(sharedPreferences: preferences);
  final prayer = PrayerTimesProvider(
    prayerTimeService: PrayerTimeService(),
    sharedPreferences: preferences,
  );
  final names = NamesOfAllahProvider(
    getNamesOfAllahUseCase: GetNamesOfAllahUseCase(
      namesOfAllahRepository: _FakeNamesRepository(assetNames),
    ),
  );
  // شاشة البداية هي التي تحمّل الأسماء في التطبيق، والـ provider لا يحمّلها
  // في مُنشئه، فلولا هذا السطر تبقى بطاقة اسم عشوائية فارغة في الاختبار.
  await names.loadNamesOfAllah();
  final surah = SurahProvider(
    getSurahUseCase: GetSurahUseCase(
      surahRepository: _FakeSurahRepository(),
    ),
  );
  final theme = ThemeProvider(prefs: preferences);
  return _AzkarHarness(
    repository: repository,
    azkar: azkar,
    favorites: favorites,
    prayer: prayer,
    names: names,
    surah: surah,
    theme: theme,
    preferences: preferences,
  );
}

List<SingleChildWidget> _harnessProviders(_AzkarHarness harness) => [
      ChangeNotifierProvider.value(value: harness.azkar),
      ChangeNotifierProvider.value(value: harness.favorites),
      ChangeNotifierProvider.value(value: harness.prayer),
      ChangeNotifierProvider.value(value: harness.names),
      ChangeNotifierProvider.value(value: harness.surah),
      ChangeNotifierProvider.value(value: harness.theme),
    ];

Widget _testApp({
  required Widget home,
  required List<SingleChildWidget> providers,
  TextScaler textScaler = const TextScaler.linear(1),
}) {
  return ScreenUtilInit(
    designSize: const Size(430, 932),
    minTextAdapt: true,
    builder: (context, _) {
      final child = MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppPalette.lightTheme,
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          );
        },
        home: home,
      );
      return providers.isEmpty
          ? child
          : MultiProvider(providers: providers, child: child);
    },
  );
}

Future<void> _setSurface(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  // مزامنة إلزامية: `setSurfaceSize` وحدها تغيّر قياس التخطيط فقط وتترك
  // `view.physicalSize` على 800×600 (الوضع الأفقي الافتراضي)، فيبقى MediaQuery
  // يبلّغ اتجاهًا ومقاسًا لا يطابقان الشاشة فعليًا — وهما مصدر اتجاه الشبكة
  // ومقياس ScreenUtil. على الجهاز يتحرّكان معًا، فنحرّكهما معًا هنا.
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
    tester.view.resetPhysicalSize();
  });
}

Future<void> _setNarrowSurface(WidgetTester tester) =>
    _setSurface(tester, const Size(320, 600));

Future<void> _setTallSurface(WidgetTester tester) =>
    _setSurface(tester, const Size(430, 1200));

Future<void> _setWideSurface(WidgetTester tester) =>
    _setSurface(tester, const Size(1000, 1200));

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void _expectNoException(WidgetTester tester) {
  expect(tester.takeException(), isNull);
}

class _AddSheetHost extends StatelessWidget {
  const _AddSheetHost({
    required this.provider,
    required this.onSaved,
  });

  final AzkarProvider provider;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => AzkarFormSheet(onChangeFilter: onSaved),
              );
            },
            child: const Text('open add'),
          ),
        ),
      ),
    );
  }
}

class _EditSheetHost extends StatelessWidget {
  const _EditSheetHost({
    required this.provider,
    required this.category,
    required this.currentAzkar,
  });

  final AzkarProvider provider;
  final String category;
  final List<ZekrEntity> currentAzkar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => AzkarFormSheet(
                  initialCategory: category,
                  currentAzkar: currentAzkar,
                ),
              );
            },
            child: const Text('open edit'),
          ),
        ),
      ),
    );
  }
}

class _SearchHost extends StatefulWidget {
  const _SearchHost();

  @override
  State<_SearchHost> createState() => _SearchHostState();
}

class _SearchHostState extends State<_SearchHost> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SearchBarWidget(
          searchController: _controller,
          onChanged: (value) => setState(() => _query = value),
          onClear: () => setState(() {
            _controller.clear();
            _query = '';
          }),
          hint: 'ابحث عن ذكر أو دعاء طويل جدا',
        ),
      ),
    );
  }

  String get query => _query;
}

class _PickerHost extends StatefulWidget {
  const _PickerHost();

  @override
  State<_PickerHost> createState() => _PickerHostState();
}

class _PickerHostState extends State<_PickerHost> {
  CitySelection? selection;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () async {
              selection = await showCityPicker(context, currentCity: 'الرياض');
            },
            child: const Text('open picker'),
          ),
        ),
      ),
    );
  }
}

class _FavoriteItemHost extends StatelessWidget {
  const _FavoriteItemHost({
    required this.favorites,
    required this.category,
  });

  final FavoritesProvider favorites;
  final String category;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<FavoritesProvider>(
        builder: (context, provider, _) => AzkarGridItem(
          title: category,
          count: 3,
          isFavorite: provider.isCategoryFav(category),
          onTap: () {},
          onFavoriteTap: () {
            provider.toggleCategoryFavorite(category);
          },
          isDark: false,
        ),
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    final loader = FontLoader('Tajawal')
      ..addFont(rootBundle.load('assets/fonts/tajawal.ttf'));
    await loader.load();
    // PrayerTimesProvider re-pins the stored timezone to the platform one on
    // every load, and the test binding never answers unmocked platform
    // channels (no engine reply without runAsync). Report the same value the
    // harness seeds so that re-pin stays a no-op.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter_timezone'), (call) async => 'UTC');
  });

  testWidgets('home dashboard survives 320x600 and 2x text', (tester) async {
    await _setNarrowSurface(tester);
    final harness = await _createHarness(
      assetAzkar: List.generate(
        12,
        (index) => ZekrEntity(
          category: index.isEven ? _morning : 'أذكار المساء',
          zekr: index == 0 ? _longZekr : 'ذكر $index',
          count: '${index + 1}',
          description: '',
          reference: 'المصدر $index',
        ),
      ),
    );

    await tester.pumpWidget(
      _testApp(
        home: const HomePage(),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(PrayerTimesCard), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('home leads with navigation and keeps one header action',
      (tester) async {
    // 430x932 هو مقاس التصميم المرجعي للتطبيق (ScreenUtil designSize).
    await _setSurface(tester, const Size(430, 932));
    final harness = await _createHarness(
      assetNames: const [
        NamesOfAllahEntity(id: 1, name: 'الرحمن', text: 'رحيم'),
      ],
      assetAzkar: List.generate(
        6,
        (index) => ZekrEntity(
          category: _morning,
          zekr: 'ذكر $index',
          count: '1',
          description: '',
          reference: '',
        ),
      ),
    );

    await tester.pumpWidget(
      _testApp(
        home: const HomePage(),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);

    // لا توجد بطاقة ترويجية للويدجيت: الدليل الأولي يظهر تلقائياً عند أول
    // تشغيل عبر WidgetGuideHelper.showIfNeeded.
    expect(find.text('إضافة ويدجيت مواقيت الصلاة'), findsNothing);

    // زر الإعداد هو الإجراء الوحيد في الهيدر (المظهر والتواصل في الإعدادات).
    expect(find.byIcon(CupertinoIcons.settings), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.bubble_left_bubble_right), findsNothing);
    expect(
      find.byIcon(CupertinoIcons.moon_stars).evaluate().isEmpty &&
          find.byIcon(CupertinoIcons.sun_max).evaluate().isEmpty,
      isTrue,
    );

    // ترتيب الصفحة: مواقيت الصلاة ثم بطاقة ذكر اليوم ثم شبكة التنقل ثم
    // بطاقة اسم من أسماء الله.
    final double prayerBottom =
        tester.getBottomLeft(find.byType(PrayerTimesCard)).dy;
    final double dayZekrTop = tester.getTopLeft(find.byType(DayZekrWidget)).dy;
    final double gridTop = tester.getTopLeft(find.byType(GridView)).dy;
    final double namesCardTop =
        tester.getTopLeft(find.byType(NamesOfAllahCard)).dy;
    expect(prayerBottom, lessThan(dayZekrTop));
    expect(dayZekrTop, lessThan(gridTop));
    expect(gridTop, lessThan(namesCardTop));

    // لا عناوين أقسام ولا روابط "عرض الكل": البطاقتان تقفان بلا عنوان.
    expect(find.text('ذكر اليوم'), findsNothing);
    expect(find.text(AppConstants.allAzkarPageTitle), findsNothing);
    expect(find.text('عرض الكل'), findsNothing);
    expect(find.byType(TextButton), findsNothing);

    // الوجهات الست في الشبكة: القرآن ثم الأذكار ثم الأدعية في الصف الأول،
    // وأسماء الله والتسبيح والقبلة في الصف الثاني.
    final Finder quranTile = find.text(AppConstants.holyQuran);
    final Finder azkarTile = find.text(AppConstants.azkarCategory);
    final Finder ad3yaTile = find.text(AppConstants.ad3yaCategory);
    // البطاقة السفلية تحمل العنوان نفسه، فنقصر بحثنا على داخل الشبكة.
    final Finder namesTile = find.descendant(
      of: find.byType(GridView),
      matching: find.text(AppConstants.namesOfAllah),
    );
    final Finder tasbehTile = find.text(AppConstants.tasbeh);
    final Finder qiblaTile = find.text(AppConstants.qibla);

    expect(find.byType(Component), findsNWidgets(6));

    // أيقونات إسلامية: كل بطاقة أيقونة واحدة من طقم الأيقونات الإسلامية
    // (خط IslamicIcons) بلون واحد، ولا صور assets. كل الأيقونات من نفس الطقم
    // حتى لا تتنافر الشبكة.
    final Finder tileIcons = find.descendant(
      of: find.byType(GridView),
      matching: find.byType(Icon),
    );
    expect(tileIcons, findsNWidgets(6));
    expect(
      find.descendant(of: find.byType(GridView), matching: find.byType(Image)),
      findsNothing,
    );
    for (int i = 0; i < 6; i++) {
      final Icon tileIcon = tester.widget<Icon>(tileIcons.at(i));
      expect(tileIcon.color, AppPalette.mainColor);
      expect(tileIcon.icon!.fontFamily, 'IslamicIcons');
      expect(tileIcon.icon!.fontPackage, 'flutter_islamic_icons');
    }
    for (final Finder tile in [
      quranTile,
      azkarTile,
      ad3yaTile,
      namesTile,
      tasbehTile,
      qiblaTile
    ]) {
      expect(tile, findsOneWidget);
      // عنوان أطول بطاقة هو "أسماء الله الحسنى"، فلو اتقطع لظهر "أسماء الله..."
      expect(
        tester.renderObject<RenderParagraph>(tile).didExceedMaxLines,
        isFalse,
        reason: 'عنوان البطاقة اتقطع: ${tester.widget<Text>(tile).data}',
      );
    }

    // أول ثلاثة في صف واحد بنفس الارتفاع، والثلاثة التالية تحته.
    final double quranTop = tester.getTopLeft(quranTile).dy;
    expect(tester.getTopLeft(azkarTile).dy, closeTo(quranTop, 1));
    expect(tester.getTopLeft(ad3yaTile).dy, closeTo(quranTop, 1));
    expect(tester.getTopLeft(namesTile).dy, greaterThan(quranTop + 50));

    // كل بطاقة تفتح صفحتها: الأذكار تفتح صفحة الأذكار، والأدعية تفتح صفحة
    // الأدعية، وأسماء الله تفتح صفحة الأسماء. المفضلة لم تعد في الشبكة.
    // انتقال الصفحة يستغرق أكثر من 100ms التي تم pump عليها في _settle، فتبقى
    // المسار الخارج واقفاً فوق الشاشة ويبتلع النقرة التالية. لذلك نضخ حتى
    // ينتهي الانتقال: pumpAndSettle غير صالح هنا لأن مؤقّت عدّاد المواقيت
    // يجدّد الإطار كل ثانية فلا يستقر أبداً.
    Future<void> settleRoute() async {
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> popPage(Type page) async {
      Navigator.of(tester.element(find.byType(page))).pop();
      await settleRoute();
      expect(find.byType(page), findsNothing);
    }

    await tester.tap(ad3yaTile);
    await settleRoute();
    expect(find.byType(Ad3yaPage), findsOneWidget);
    await popPage(Ad3yaPage);

    await tester.tap(azkarTile);
    await settleRoute();
    expect(find.byType(AllAzkarPage), findsOneWidget);
    await popPage(AllAzkarPage);

    await tester.tap(namesTile);
    await settleRoute();
    expect(find.byType(NamesOfAllahPage), findsOneWidget);
    await popPage(NamesOfAllahPage);

    expect(find.text(AppConstants.favoriteCategory), findsNothing);

    _expectNoException(tester);
  });

  testWidgets('splash navigation runs onReady after replacing splash',
      (tester) async {
    await _setWideSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    );
    final tasbeh = TasbehProvider(sharedPreferences: harness.preferences);
    final notifications = _FakeNotificationProvider();
    var ready = false;

    await tester.pumpWidget(
      _testApp(
        home: SplashPage(onReady: () => ready = true),
        providers: [
          ..._harnessProviders(harness),
          ChangeNotifierProvider.value(value: tasbeh),
          ChangeNotifierProvider<NotificationProvider>.value(
            value: notifications,
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(HomePage), findsOneWidget);
    _expectNoException(tester);
    expect(ready, isTrue);
  });

  testWidgets('details counts, favorites, and completes', (tester) async {
    await _setTallSurface(tester);
    final entity = const ZekrEntity(
      category: _morning,
      zekr: 'ذكر الصباح',
      count: '2',
      description: '',
      reference: '',
    );
    final harness = await _createHarness(assetAzkar: [entity]);

    await tester.pumpWidget(
      _testApp(
        home: const AzkarDetailsPage(
          title: _morning,
          categoryName: _morning,
        ),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    expect(find.text('غير موجود'), findsNothing);

    final counter = find.byType(ZekrCounterPill);
    await tester.ensureVisible(counter);
    await tester.tap(counter);
    await _settle(tester);
    expect(
      harness.azkar.remainingFor(entity.zekr, 2, category: _morning, index: 0),
      1,
    );

    await tester.tap(find.byIcon(Icons.star_outline_rounded));
    await _settle(tester);
    expect(
      harness.favorites.isItemFav('$_morning\u0000${entity.zekr}'),
      isTrue,
    );
    expect(
      harness.azkar.remainingFor(entity.zekr, 2, category: _morning, index: 0),
      1,
    );

    await tester.tap(counter);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(harness.azkar.completedIndexOf(_morning), 1);
    expect(find.text('أحسنت! 🎉'), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('details layout survives 320x600 at 2x text', (tester) async {
    await _setNarrowSurface(tester);
    final entity = const ZekrEntity(
      category: _morning,
      zekr: _longZekr,
      count: '2',
      description: '',
      reference: 'مرجع طويل جدا لاختبار إعادة التغليف',
    );
    final harness = await _createHarness(assetAzkar: [entity]);

    await tester.pumpWidget(
      _testApp(
        home: const AzkarDetailsPage(
          title: _morning,
          categoryName: _morning,
        ),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);

    expect(find.byType(AzkarDetailsPage), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('all azkar search and favorite work', (tester) async {
    await _setTallSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
      customAzkar: const [
        ZekrEntity(
          category: _custom,
          zekr: 'ذكر مخصص',
          count: '2',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(selectedFilter: 'أذكاري'),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    final customCard = find.byKey(const Key('custom_cat_$_custom'));
    expect(find.text(_custom), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'مذكراتي');
    await _settle(tester);
    expect(find.text('١ ذكر'), findsOneWidget);

    final favoriteButton = find.descendant(
      of: customCard,
      matching: find.byIcon(Icons.star_border_rounded),
    );
    expect(favoriteButton, findsOneWidget);
    await tester.tap(favoriteButton);
    await _settle(tester);
    expect(harness.favorites.isCategoryFav(_custom), isTrue);
    _expectNoException(tester);
  });

  testWidgets('all azkar shows a two column grid with three tabs',
      (tester) async {
    await _setTallSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
        ZekrEntity(
          category: 'أذكار المساء',
          zekr: 'ذكر المساء',
          count: '1',
          description: '',
          reference: '',
        ),
        ZekrEntity(
          category: 'دعاء الكرب',
          zekr: 'دعاء الكرب',
          count: '4',
          description: '',
          reference: '',
        ),
      ],
      extraPreferences: {
        PrefsKeys.favoriteCategories: [_morning],
      },
    );

    await tester.pumpWidget(
      _testApp(
          home: const AllAzkarPage(), providers: _harnessProviders(harness)),
    );
    await _settle(tester);

    // ثلاثة تبويبات: الأذكار وأذكاري والمفضلة.
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('الأذكار'), findsOneWidget);
    expect(find.text('أذكاري'), findsOneWidget);
    expect(find.text('المفضلة'), findsOneWidget);

    // الأذكار في تبويب واحد، لا شرائح تصنيف.
    expect(find.text('الصباح'), findsNothing);
    expect(find.text('الأدعية'), findsNothing);

    // موضوعات الأدعية لصفحتها هي، فلا تظهر هنا.
    expect(find.text('دعاء الكرب'), findsNothing);

    // شبكة بعمودين: بطاقة السور المثبّتة وموضوعا الأذكار، فالصف الأول
    // بطاقة السور يمين وموضوع الصباح يساره.
    final gridTiles = find.byType(AzkarGridItem);
    expect(gridTiles, findsNWidgets(3));
    final firstRow = tester.getRect(gridTiles.at(0));
    final secondRow = tester.getRect(gridTiles.at(1));
    expect((firstRow.top - secondRow.top).abs(), lessThan(1));
    // RTL: العنصر الأول في الشبكة على اليمين، فالثاني يسار أول.
    expect(secondRow.left, lessThan(firstRow.left));
    expect((firstRow.width - secondRow.width).abs(), lessThan(1));
    _expectNoException(tester);
  });

  testWidgets('all azkar pins the short surah card and opens its list',
      (tester) async {
    await _setTallSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
          home: const AllAzkarPage(), providers: _harnessProviders(harness)),
    );
    await _settle(tester);

    final pinned = find.widgetWithText(
      AzkarGridItem,
      AppConstants.shortSurahsTitle,
    );
    expect(pinned, findsOneWidget);
    // بطاقة السور أول الشبكة قبل موضوع الصباح.
    expect(
      tester.getTopLeft(pinned).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.text(_morning)).dy),
    );
    _expectNoException(tester);

    await tester.tap(pinned);
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SurahListPage), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('all azkar mine tab lists only custom categories',
      (tester) async {
    await _setTallSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
      customAzkar: const [
        ZekrEntity(
          category: _custom,
          zekr: 'ذكر مخصص',
          count: '2',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(selectedFilter: 'أذكاري'),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);

    expect(find.text(_custom), findsOneWidget);
    // موضوع البيانات المدمجة لا يظهر في تبويب أذكاري.
    expect(find.byType(AzkarGridItem), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('grid card keeps the favorite star off the icon', (tester) async {
    await _setNarrowSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
      extraPreferences: {
        PrefsKeys.favoriteCategories: [_morning],
      },
    );

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);

    // الشبكة تحمل أيضاً بطاقة السور المثبّتة، فنحصر البحث على بطاقة
    // موضوع الصباح وحدها.
    final cardFinder = find.ancestor(
      of: find.byIcon(Icons.wb_sunny_rounded),
      matching: find.byType(AzkarGridItem),
    );
    final card = tester.getRect(cardFinder);
    // النجمة نفسها في تبويب المفضلة، فنقصر البحث على داخل البطاقة.
    final icon = tester.getRect(
      find.descendant(
          of: cardFinder, matching: find.byIcon(Icons.wb_sunny_rounded)),
    );
    final star = tester.getRect(
      find.descendant(
          of: cardFinder, matching: find.byIcon(Icons.star_rounded)),
    );

    // النجمة في طرف البطاقة المقابل للأيقونة (يسار في العربية) لا فوقها.
    expect(icon.overlaps(star), isFalse);
    expect(star.left, lessThan(icon.left));
    expect(card.left, lessThanOrEqualTo(star.left));
    _expectNoException(tester);
  });

  testWidgets('azkar topic without a keyword takes the prayer icon',
      (tester) async {
    await _setTallSurface(tester);
    const plain = 'أذكار المناسبات';
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: plain,
          zekr: 'ذكر المناسبة',
          count: '1',
          description: '',
          reference: '',
        ),
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);

    // موضوع بلا كلمة مميّزة يأخذ أيقونة الصلاة، وموضوع الصباح يحتفظ بشمسه.
    final prayerCards = find.ancestor(
      of: find.byIcon(FlutterIslamicIcons.prayingPerson),
      matching: find.byType(AzkarGridItem),
    );
    expect(prayerCards, findsOneWidget);
    expect(find.byIcon(Icons.wb_sunny_rounded), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('all azkar favorites tab ignores dua favorites', (tester) async {
    await _setTallSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
        ZekrEntity(
          category: 'دعاء الكرب',
          zekr: 'دعاء الكرب',
          count: '4',
          description: '',
          reference: '',
        ),
      ],
      extraPreferences: {
        PrefsKeys.favoriteCategories: [_morning, 'دعاء الكرب'],
      },
    );

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(selectedFilter: 'المفضلة'),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);

    expect(find.text(_morning), findsOneWidget);
    expect(find.text('دعاء الكرب'), findsNothing);
    _expectNoException(tester);
  });

  testWidgets('all azkar layout survives 320x600 at 2x text', (tester) async {
    await _setNarrowSurface(tester);
    final harness = await _createHarness(
      customAzkar: const [
        ZekrEntity(
          category: _custom,
          zekr: 'ذكر مخصص',
          count: '2',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(selectedFilter: 'أذكاري'),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);

    expect(find.byType(AllAzkarPage), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('favorite items page removes an item on narrow large text',
      (tester) async {
    await _setNarrowSurface(tester);
    final harness = await _createHarness(
      extraPreferences: {
        PrefsKeys.favoriteItems: ['$_morning\u0000$_longZekr'],
      },
    );

    await tester.pumpWidget(
      _testApp(
        home: const FavoriteItemsPage(),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);
    expect(find.text(_longZekr), findsOneWidget);
    _expectNoException(tester);

    final favoriteButton = find.byIcon(Icons.star_rounded);
    await tester.ensureVisible(favoriteButton);
    await _settle(tester);
    await tester.tap(favoriteButton);
    await _settle(tester);
    expect(find.text('قائمة المحفوظات فارغة'), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('long AzkarGridItem and custom field survive 320x600 at 2x text',
      (tester) async {
    await _setNarrowSurface(tester);
    final controller = TextEditingController(text: _longZekr);

    await tester.pumpWidget(
      _testApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                // الشبكة تعطي البطاقة ارتفاعاً محدداً (childAspectRatio)،
                // فنمنحه هنا نفس المعاملة بدل ارتفاعٍ غير مقيد.
                SizedBox(
                  height: 176,
                  child: AzkarGridItem(
                    title: 'فئة ذات اسم طويل جدا يتجاوز عرض البطاقة',
                    count: 1000000,
                    isFavorite: false,
                    onTap: () {},
                    onFavoriteTap: () {},
                    isDark: false,
                  ),
                ),
                CustomTextField(
                  controller: controller,
                  label: 'نص أطول للتأكد من التفاف الحقل',
                  hint: _longZekr,
                  icon: Icons.notes,
                  maxLines: 4,
                ),
              ],
            ),
          ),
        ),
        providers: const [],
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);
    expect(find.byType(AzkarGridItem), findsOneWidget);
    expect(find.byType(CustomTextField), findsOneWidget);
    _expectNoException(tester);

    controller.dispose();
  });

  testWidgets('search bar typing and clearing work on narrow large text',
      (tester) async {
    await _setNarrowSurface(tester);

    await tester.pumpWidget(
      _testApp(
        home: const _SearchHost(),
        providers: const [],
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);
    expect(find.byType(SearchBarWidget), findsOneWidget);
    _expectNoException(tester);

    await tester.enterText(find.byType(TextFormField), 'دعاء');
    await _settle(tester);
    expect(
        tester.state<_SearchHostState>(find.byType(_SearchHost)).query, 'دعاء');
    expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
    _expectNoException(tester);

    await tester.tap(find.byIcon(Icons.cancel_rounded));
    await _settle(tester);
    expect(tester.state<_SearchHostState>(find.byType(_SearchHost)).query, '');
    expect(find.byIcon(Icons.cancel_rounded), findsNothing);
    _expectNoException(tester);
  });

  testWidgets('city picker searches and returns a city', (tester) async {
    await _setTallSurface(tester);

    await tester.pumpWidget(
      _testApp(
        home: const _PickerHost(),
        providers: const [],
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open picker'));
    await _settle(tester);
    _expectNoException(tester);
    expect(find.text('اختر المدينة'), findsOneWidget);
    _expectNoException(tester);

    await tester.enterText(find.byType(TextField), 'القاهرة');
    await _settle(tester);
    final cityTile = find.widgetWithText(ListTile, 'القاهرة');
    expect(cityTile, findsOneWidget);
    _expectNoException(tester);

    await tester.tap(cityTile);
    await _settle(tester);
    final host = tester.state<_PickerHostState>(find.byType(_PickerHost));
    expect(host.selection?.city?.name, 'القاهرة');
    _expectNoException(tester);
  });

  testWidgets('city picker layout survives 320x600 at 2x text', (tester) async {
    await _setNarrowSurface(tester);

    await tester.pumpWidget(
      _testApp(
        home: const _PickerHost(),
        providers: const [],
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open picker'));
    await _settle(tester);

    expect(find.text('اختر المدينة'), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('add bottom sheet has no layout errors on narrow large text',
      (tester) async {
    await _setNarrowSurface(tester);
    final harness = await _createHarness();

    await tester.pumpWidget(
      _testApp(
        home: _AddSheetHost(
          provider: harness.azkar,
          onSaved: () {},
        ),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open add'));
    await _settle(tester);
    expect(find.byType(AzkarFormSheet), findsOneWidget);
    expect(find.text('إضافة أذكار جديدة'), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('add bottom sheet saves Arabic-Indic repetition count',
      (tester) async {
    await _setWideSurface(tester);
    final harness = await _createHarness();
    var filterChanged = false;

    await tester.pumpWidget(
      _testApp(
        home: _AddSheetHost(
          provider: harness.azkar,
          onSaved: () => filterChanged = true,
        ),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open add'));
    await _settle(tester);
    _expectNoException(tester);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'أذكار السفر');
    await tester.enterText(fields.at(1), '٣');
    await tester.enterText(fields.at(2), 'ذكر الرحلة');
    final saveButton = find.widgetWithText(ElevatedButton, 'حفظ الكل');
    tester.widget<ElevatedButton>(saveButton).onPressed!();
    await _settle(tester);

    expect(harness.repository.customAzkar, hasLength(1));
    expect(harness.repository.customAzkar.single.category, 'أذكار السفر');
    expect(harness.repository.customAzkar.single.zekr, 'ذكر الرحلة');
    expect(harness.repository.customAzkar.single.count, '3');
    expect(filterChanged, isTrue);
    _expectNoException(tester);
  });

  testWidgets('add bottom sheet rejects a zero repetition count',
      (tester) async {
    await _setWideSurface(tester);
    final harness = await _createHarness();
    var filterChanged = false;

    await tester.pumpWidget(
      _testApp(
        home: _AddSheetHost(
          provider: harness.azkar,
          onSaved: () => filterChanged = true,
        ),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open add'));
    await _settle(tester);
    _expectNoException(tester);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'أذكار صفرية');
    await tester.enterText(fields.at(1), '٠');
    await tester.enterText(fields.at(2), 'ذكر لا يمكن عدّه');
    final saveButton = find.widgetWithText(ElevatedButton, 'حفظ الكل');
    tester.widget<ElevatedButton>(saveButton).onPressed!();
    await _settle(tester);

    _expectNoException(tester);
    expect(harness.repository.customAzkar, isEmpty);
    expect(filterChanged, isFalse);
  });

  testWidgets('edit bottom sheet has no layout errors on narrow large text',
      (tester) async {
    await _setNarrowSurface(tester);
    const entity = ZekrEntity(
      category: _custom,
      zekr: _longZekr,
      count: '1000',
      description: '',
      reference: '',
    );
    final harness = await _createHarness(customAzkar: const [entity]);

    await tester.pumpWidget(
      _testApp(
        home: _EditSheetHost(
          provider: harness.azkar,
          category: _custom,
          currentAzkar: const [entity],
        ),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open edit'));
    await _settle(tester);
    expect(find.byType(AzkarFormSheet), findsOneWidget);
    expect(find.text('تعديل الأذكار المخصصة'), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('edit bottom sheet updates category and category favorite',
      (tester) async {
    await _setWideSurface(tester);
    const entity = ZekrEntity(
      category: _custom,
      zekr: 'ذكر قديم',
      count: '1',
      description: '',
      reference: '',
    );
    final harness = await _createHarness(
      customAzkar: const [entity],
      extraPreferences: {
        PrefsKeys.favoriteCategories: [_custom],
        PrefsKeys.favoriteItems: ['$_custom\u0000ذكر قديم'],
      },
    );

    await tester.pumpWidget(
      _testApp(
        home: _EditSheetHost(
          provider: harness.azkar,
          category: _custom,
          currentAzkar: const [entity],
        ),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open edit'));
    await _settle(tester);
    _expectNoException(tester);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'أذكار جديدة');
    await tester.enterText(fields.at(1), '٤');
    await tester.enterText(fields.at(2), 'ذكر معدل');
    final saveButton = find.widgetWithText(ElevatedButton, 'تعديل وحفظ');
    tester.widget<ElevatedButton>(saveButton).onPressed!();
    await _settle(tester);

    expect(harness.repository.customAzkar, hasLength(1));
    expect(harness.repository.customAzkar.single.category, 'أذكار جديدة');
    expect(harness.repository.customAzkar.single.zekr, 'ذكر معدل');
    expect(harness.repository.customAzkar.single.count, '4');
    expect(harness.favorites.isCategoryFav('أذكار جديدة'), isTrue);
    _expectNoException(tester);
  });

  testWidgets('edit bottom sheet migrates item favorite when zekr text changes',
      (tester) async {
    await _setWideSurface(tester);
    const entity = ZekrEntity(
      category: _custom,
      zekr: 'ذكر قديم',
      count: '1',
      description: '',
      reference: '',
    );
    final harness = await _createHarness(
      customAzkar: const [entity],
      extraPreferences: {
        PrefsKeys.favoriteItems: ['$_custom\u0000ذكر قديم'],
      },
    );

    await tester.pumpWidget(
      _testApp(
        home: _EditSheetHost(
          provider: harness.azkar,
          category: _custom,
          currentAzkar: const [entity],
        ),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open edit'));
    await _settle(tester);
    _expectNoException(tester);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), '٤');
    await tester.enterText(fields.at(2), 'ذكر معدل');
    final saveButton = find.widgetWithText(ElevatedButton, 'تعديل وحفظ');
    tester.widget<ElevatedButton>(saveButton).onPressed!();
    await _settle(tester);

    expect(harness.repository.customAzkar.single.zekr, 'ذكر معدل');
    expect(harness.favorites.isItemFav('$_custom\u0000ذكر معدل'), isTrue);
    _expectNoException(tester);
  });

  testWidgets('confirmed custom category delete persists through provider',
      (tester) async {
    final harness = await _createHarness(
      customAzkar: const [
        ZekrEntity(
          category: _custom,
          zekr: 'حذفني',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(selectedFilter: 'أذكاري'),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('custom_cat_$_custom')), findsOneWidget);
    _expectNoException(tester);

    await tester.drag(
      find.byKey(const Key('custom_cat_$_custom')),
      const Offset(-500, 0),
    );
    await _settle(tester);
    expect(find.widgetWithText(ElevatedButton, 'حذف'), findsOneWidget);
    _expectNoException(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(harness.repository.customAzkar, isEmpty);
    expect(harness.azkar.customCategories, isEmpty);
    _expectNoException(tester);
  });

  testWidgets('failed custom category delete rebuilds Dismissible safely',
      (tester) async {
    final harness = await _createHarness(
      customAzkar: const [
        ZekrEntity(
          category: _custom,
          zekr: 'يبقى',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    )
      ..repository.failDelete = true;

    await tester.pumpWidget(
      _testApp(
        home: const AllAzkarPage(selectedFilter: 'أذكاري'),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);

    await tester.drag(
      find.byKey(const Key('custom_cat_$_custom')),
      const Offset(-500, 0),
    );
    await _settle(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'حذف'));
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 500));

    _expectNoException(tester);
    expect(harness.repository.customAzkar, hasLength(1));
    expect(harness.azkar.customCategories, contains(_custom));
  });

  testWidgets('day zekr card shadow is neutral, not a colored glow',
      (tester) async {
    await _setSurface(tester, const Size(430, 932));
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: 'ذكر الصباح',
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const HomePage(),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);

    final Finder cardContainer = find
        .descendant(
          of: find.byType(DayZekrWidget),
          matching: find.byType(Container),
        )
        .first;
    final BoxDecoration decoration =
        tester.widget<Container>(cardContainer).decoration! as BoxDecoration;
    final List<BoxShadow> shadows = decoration.boxShadow!;

    // Was mainColor @25% with offset (0,10); now a neutral black shadow.
    expect(shadows.length, 1);
    expect(shadows.single.color,
        AppPalette.cardShadow(Brightness.light).single.color);
    expect(shadows.single.offset, const Offset(0, 6));

    _expectNoException(tester);
  });

  testWidgets('day zekr refreshes and uses Arabic digits', (tester) async {
    await _setWideSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: _longZekr,
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const Scaffold(
          body: SingleChildScrollView(child: DayZekrWidget()),
        ),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    final dateFinder = find.descendant(
      of: find.byType(DayZekrWidget),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data?.contains('،') ?? false) &&
            (widget.data?.length ?? 0) < 60,
      ),
    );
    expect(dateFinder, findsOneWidget);
    expect(tester.widget<Text>(dateFinder).data, isNot(matches(RegExp(r'\d'))));

    await tester.tap(find.byIcon(CupertinoIcons.refresh));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_longZekr), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('day zekr layout survives 320x600 at 2x text', (tester) async {
    await _setNarrowSurface(tester);
    final harness = await _createHarness(
      assetAzkar: const [
        ZekrEntity(
          category: _morning,
          zekr: _longZekr,
          count: '1',
          description: '',
          reference: '',
        ),
      ],
    );

    await tester.pumpWidget(
      _testApp(
        home: const Scaffold(
          body: SingleChildScrollView(child: DayZekrWidget()),
        ),
        providers: _harnessProviders(harness),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await _settle(tester);

    expect(find.byType(DayZekrWidget), findsOneWidget);
    _expectNoException(tester);
  });

  testWidgets('two rapid favorite taps apply add then remove', (tester) async {
    final harness = await _createHarness();

    await tester.pumpWidget(
      _testApp(
        home: _FavoriteItemHost(
          favorites: harness.favorites,
          category: 'قسم سريع',
        ),
        providers: _harnessProviders(harness),
      ),
    );
    await _settle(tester);
    expect(harness.favorites.isCategoryFav('قسم سريع'), isFalse);
    _expectNoException(tester);

    await tester.tap(find.byIcon(Icons.star_border_rounded));
    await tester.tap(find.byIcon(Icons.star_border_rounded));
    await _settle(tester);

    _expectNoException(tester);
    expect(harness.favorites.isCategoryFav('قسم سريع'), isFalse);
  });
}
