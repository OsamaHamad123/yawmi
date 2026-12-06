# 05 · Yawmi v2: التدقيق التقني وخطة الهندسة

> النطاق: تدقيق صريح لكود v1 الحالي (`lib/`, `test/`, `supabase/migrations/20261205000100_init_schema.sql`, CI، إعدادات Android)، ثم خطة الـ design system بـ Flutter، ثم roadmap تقني لـ v2 مقسّم على workstreams متوازية.
> كل أرقام السطور مأخوذة من الكود الحالي (commit `12b5eae`). المستند لا يحتوي أي secret أو project ref أو بيانات شخصية.
> **لم يُعدَّل أي كود ولم تُطبَّق أي migration.** الـ migrations المقترحة في §6 هي ملفات جديدة فقط.

---

## 0. الخلاصة بسطرين

الأساس **أنظف من المعتاد** لمشروع "ship tonight": ملفات صغيرة (أكبر ملف غير مولّد ≈ 275 سطر)، domain logic نقي وقابل للاختبار (`ProgramCalendar`, `StatsCalculator`, `MoneyCalculator`, `WeekPlan`)، cache-first فعلي، و`strict-casts` مفعّل.
لكن **طبقة الـ offline/sync فيها مشاكل ممكن تضيّع بيانات بصمت**، وفي **bug تاريخ/توقيت (DST في مصر)** يكسر حساب الأسبوع كل أحد طول الصيف، و**التنبيهات على Android 13+ عملياً معطّلة لحد ما المستخدم يدوّر على زر في الإعدادات**، وفي **ثغرة خصوصية**: أي حدا يعمل sign-up بيقدر يقرأ الخطة الشخصية كاملة. هدول لازم ينحلّوا **قبل** الـ redesign.

---

## 1. Audit

### 1.1 جودة الـ Architecture

| البند | التقييم | ملاحظات |
|---|---|---|
| Feature-first + Clean layers | جيد | `domain` نقي (interfaces + pure logic)، `data` فيه Supabase+Hive، `presentation` فيه Cubits+widgets. |
| حجم الملفات / god-widgets | جيد | لا يوجد god-widget. أكبرها `today_cubit.dart` (274) و`local_notification_scheduler.dart` (255). `TodayPage` بيمرّر 14 callback لـ `HabitsCard` (`today_page.dart:101-116`) وهذا "prop drilling" بدل god-widget؛ مقبول لكن بالـ redesign الأفضل `HabitsCard` يقرأ الـ cubit مباشرة عبر `BlocSelector`. |
| Pure logic testable | ممتاز | Calculators بلا IO وبلا clock (clock injectable بالـ cubits). |
| DI | متوسط | `get_it` مع `registerFactory` للـ cubits صح. لكن الصفحات تنادي `sl<T>()` مباشرة (8 صفحات)، و`LocalNotificationScheduler` بياخد `GetIt` نفسه كـ dependency (`local_notification_scheduler.dart:26-29`) = service locator جوّا الـ data layer. |
| Reactivity | ضعيف | الـ repositories كلها pull-based (`cached*()` + `refresh*()`)، ما في `watch()`. النتيجة: staleness بين التابات (تفاصيل في 1.4). |
| Code generation | جيد | freezed 3 + json_serializable مع `field_rename: snake`. الملفات المولّدة committed **و**CI بيعيد توليدها؛ ما في check إنهم متطابقين. |

### 1.2 Layering violations

1. **Repositories بتقرأ الـ storage format الداخلي للـ SyncQueue**: `supabase_money_repository.dart:88-92` و`supabase_stats_repository.dart:55-59` بيعملوا parse لـ `sync_queue` box (`op['row']`, `op['match']`). أي تغيير بشكل الـ op بيكسرهم بصمت. لازم `SyncQueue.pendingKeys(table)` API.
2. **Notifications بتقرأ Hive box تبع Today مباشرة**: `local_notification_scheduler.dart:205-213` (`_sl<LocalStore>().get('days', …)`) بدل `DayRepository.cachedDay`.
3. **Box names كـ strings مشتركة** (`'days'`, `'expenses'`) بين today/stats/money/notifications/export بدون owner واحد. اقتراح: `abstract final class Boxes { static const days = 'days'; … }` + كل box له repository واحد مالك.
4. **`auth_cubit.dart:3`** بيستورد `supabase_flutter` بالـ presentation (لـ `AuthException`). الأفضل الـ repository يحوّل الأخطاء لـ `AuthFailure` domain enum.
5. **Cross-feature coupling**: `today` → `notifications/domain` + `profile/domain`؛ `notifications/data` → `week/domain` + `profile/domain`؛ `week/domain` → `roadmap/domain`؛ `settings` → `export`, `notifications`, `profile`, `auth`. كلها عبر interfaces (جيد)، بس `profile` و`areas` صاروا عملياً core: انقلهم لـ `lib/core/program/` أو `lib/shared/`.

### 1.3 Duplication

- **Labels مكررة بنصوص مختلفة**: تصنيفات المصروف بـ `TodayFormat.category` (`today_format.dart`) و`MoneyFormat.category` (`money_format.dart`) مع مجموعتين strings منفصلتين (`TodayStrings.category*` vs `MoneyStrings.cat*`). أسماء الصلوات مكررة بـ `TodayFormat.prayer` و`LocalNotificationScheduler._prayerName` (`:248-254`). → enum extensions واحدة بـ `lib/core/l10n/labels.dart`.
- **نمط cache-first-then-refresh** مكتوب يدوياً بكل repository مع **قواعد pending مختلفة**: day/expense/tasks/progress بيستخدموا `pendingCount > 0` global، money/stats بيستخدموا per-id. → helper موحّد `OfflineCollection<T>` (انظر §5.1).
- **Formatting الأرقام**: `arNum` + `NumberFormat` + `DateFormat('…','ar')` منتشرين بـ `today_format`, `money_format`, وwidgets. → `lib/core/design_system/format/`.
- **Profile/areas refresh** بينعمل من `_warmUp` و`WeekCubit.load` و`RoadmapCubit.load` و`SettingsCubit.load` = 3-4 network calls متطابقة لما تفتح التابات.

### 1.4 Sync / offline correctness

الوضع الحالي: كل write = (1) cache بـ Hive، (2) enqueue op كامل (`upsert` full row أو `delete` by match)، (3) `flush()` بيعيد التشغيل بالترتيب ويوقف عند أول فشل.

| المحور | المشكلة | الأثر |
|---|---|---|
| **Retries / error classification** | `sync_queue.dart:93-97`: **أي** `PostgrestException` = drop نهائي. هذا يشمل JWT expired (PGRST301/401)، 5xx/503، 429 rate-limit، وأخطاء مؤقتة. | **فقدان بيانات صامت**. أخطر bug بالـ app. |
| **Dead letters** | لا يوجد. الـ op المرفوض بيختفي بـ `debugPrint` فقط. | المستخدم ما بيعرف إن تسجيله ما وصل. |
| **Backoff** | ما في. timer كل دقيقة + كل write + resume. | مقبول حالياً، بس بلا jitter/backoff عند 5xx. |
| **Ordering** | key = `microsecondsSinceEpoch_uuid` (`:49`) → يعتمد على wall clock. تغيير ساعة الجهاز/NTP ممكن يقلب ترتيب `delete` قبل `upsert` لنفس الـ expense → المصروف المحذوف يرجع. | نادر لكنه data corruption. استخدم counter monotonic محفوظ بـ `meta` box. |
| **Concurrency** | `_enqueue` → `flush()` بيرجع فوراً لو في flush شغال (`:56`)، والـ flush الشغال ماشي على snapshot قديم (`:59`). | الـ op الجديد بيستنى لحد 60 ثانية/resume. لازم `_dirty` flag وloop لحد ما يفضى. |
| **Conflicts (multi-device)** | Upsert للـ **row كامل**: `days` (`supabase_day_repository.dart:59-61`) و`tasks` (`supabase_tasks_repository.dart:68-84`). | LWW على مستوى الـ row: لو Claude عدّل `details` لمهمة وأنت عملت toggle من cache قديم، تعديل Claude بينمسح. جهازين بيمسحوا صلوات بعض. |
| **Deletes** | ما في soft-delete ولا `updated_at` على expenses/income/tasks. `_pull` بالـ money merge-only (`supabase_money_repository.dart:63-85`)، و`fetchDay` بيحتفظ بالـ cache لو الـ server رجّع null (`supabase_day_repository.dart:46`). | حذف من جهاز تاني/SQL/Claude **ما بيوصل أبداً** للـ Money totals. |
| **Global pending gate** | `if (_sync.pendingCount > 0) return cached…` بـ day (`:39`)، expense (`:43`)، tasks (`:35`)، progress (`supabase_roadmap_repository.dart:57`). | op واحد عالق (offline طويل أو retriable دائم) **بيوقف كل الـ pulls بالتطبيق** → مهام Claude يوم الجمعة ما بتظهر. |
| **Sign-out** | `settings_cubit.dart:117` `clearAll()` بيمسح `sync_queue` كمان. | أي تسجيل offline غير مرفوع **بيضيع** عند sign-out بدون تحذير. |
| **Redundant ops** | كل tap على +/− بيضيف full-row upsert. يوم offline = عشرات ops لنفس الـ row. | مش bug، بس coalescing (آخر op لكل key) بيخفف الشبكة. |
| **Atomicity** | `refreshProgress` يعمل `clear` ثم `putAll` (`supabase_roadmap_repository.dart:59-62`). | tap بين الاثنين بينمسح محلياً (السيرفر بياخده). |

**الحل المقترح لـ v2** (تفاصيل §5.1):
1. Field-level patches: الـ op يحمل **الأعمدة اللي تغيّرت فقط + المفاتيح**. PostgREST upsert (`merge-duplicates`) بيحدّث الأعمدة الموجودة بالـ payload فقط، فهذا وحده بيحل معظم تعارضات `days`/`tasks` بدون migration.
2. Error classifier: `retry` (network, 401/PGRST301 بعد `refreshSession()`، 408/429/5xx) vs `reject` (23xxx constraint، 22P02، 42501 RLS) → **dead-letter box** + badge بالإعدادات.
3. Pending check per key (`SyncQueue.isPending(table, key)`).
4. Delta pull بـ `updated_at > lastSyncedAt` + `deleted_at` (migration §6).
5. Sign-out: `flush()` أولاً؛ لو `pendingCount > 0` → dialog "في X تسجيلات ما انرفعت".

### 1.5 Auth / session edge cases

- **Open sign-up + RLS `using (true)` على `roadmap_items` و`areas`** (`init_schema.sql:98-99`): الـ publishable key موجود بالـ APK (طبيعي)، والـ sign-up مفتوح بالـ UI (`sign_in_page.dart:110-113`) → أي شخص بيقدر يعمل حساب ويقرأ الخطة الشخصية كاملة (الـ seed نفسه gitignored لأسباب خصوصية، فهذا يناقض القرار). **الإصلاح:** تعطيل sign-ups من Supabase Auth settings (dashboard، مش migration) + migration owner-scoped (§6) + إخفاء زر التسجيل.
- **Session storage**: تعليق `main.dart:25-26` بيقول "restores the session from secure storage" — الافتراضي بـ `supabase_flutter` هو SharedPreferences (plaintext). ومع غياب `android:allowBackup`/`dataExtractionRules` بالـ manifest (`AndroidManifest.xml:10-13`) الـ tokens + كل Hive boxes بتنعمل backup لـ Google Drive/نقل الجهاز. → custom `LocalStorage` فوق `flutter_secure_storage` + `allowBackup="false"` أو rules تستثني `app_flutter/yawmi` و`shared_prefs`.
- **Expired/revoked refresh token**: الـ router بيحوّل لـ sign-in (جيد)، لكن الـ cache والـ queue تبع المستخدم بيضلوا؛ والـ ops بتنرفض (RLS) → drop صامت (1.4).
- **`_uid` fallback لـ `''`** (`supabase_day_repository.dart:23`, `supabase_expense_repository.dart:23`, `supabase_money_repository.dart:25`): لو انكتب row قبل ما الـ session تكون جاهزة → `user_id = ''` → 22P02 → drop. الأفضل `userId` يكون required ويرمي `StateError`.
- **ناقص**: reset password، deep link لتأكيد الإيميل (`needsConfirmation` بيرجع بدون أي intent-filter)، **حذف الحساب** (شرط Google Play لأي app فيه إنشاء حساب).

### 1.6 Date / timezone handling

القاعدة بـ `Dates` ("local date keys، never toUtc") صحيحة، لكن التنفيذ بيستخدم `Duration(days: n)` و`inHours ~/ 24`، وهذا **غلط مع DST**. مصر رجّعت التوقيت الصيفي (من آخر جمعة بأبريل لآخر خميس بأكتوبر)، والبرنامج شغّال Dec 2026 → Dec 2027 يعني بيعدّي الفترة كاملة.

- **`dates.dart:45-46`** `daysBetween` = `difference().inHours ~/ 24`. بين 6 ديسمبر و2 مايو 2027 الفرق = 147 يوم − ساعة = 3527h → **146**. النتيجة: `ProgramCalendar.rawWeek` (`program_calendar.dart:17`) بيعطي الأسبوع السابق **كل يوم أحد** من ~2 مايو لـ ~24 أكتوبر 2027؛ والـ tasks/reviews بتنقرأ وتنكتب على `week_start` تبع الأسبوع الماضي يوم الأحد. **Fix:** `DateTime.utc(b.year,b.month,b.day).difference(DateTime.utc(a.year,a.month,a.day)).inDays`.
- **`dates.dart:27`** `logicalDate` بيعمل `subtract(Duration(days: 1))`: ليلة بداية الصيفي، "رايح أنام" الساعة 02:00 بيتسجّل على يوم قبل اليوم الصح.
- **`program_calendar.dart:51,54`** `start.add(Duration(days: …))` بيرجع 01:00 بالصيف بدل 00:00 (الـ key لسا صح، بس أي مقارنة `==` مع `dateOnly` بتفشل).
- **`local_notification_scheduler.dart:122`** `today.add(Duration(days: offset))`: بعد نهاية الصيفي، offset بيقع على 23:00 تبع اليوم السابق → يوم مكرر ويوم ناقص من التنبيهات. نفس الشي `:217`, `:232` على `TZDateTime`.
- **Timestamps بدون offset**: `Expense.createdAt = _clock()` (local, `today_cubit.dart:244`) و`Income.createdAt = DateTime.now()` (`money_cubit.dart:56`) بيتسلسلوا بـ `toIso8601String()` بدون `Z` (`expense.g.dart:25`) → Postgres `timestamptz` بيفسرهم UTC → مخزّنين **ساعتين/ثلاثة بالمستقبل**، وبعد refresh الترتيب بيخلط instants محلية وUTC. الـ tasks صح (`supabase_tasks_repository.dart:61` بيستخدم `toUtc()`). → `@UtcDateTimeConverter` موحّد.
- **Program start غير أحد**: `program_section.dart:16` `showDatePicker` بدون `selectableDayPredicate` → المستخدم بيقدر يختار ثلاثاء، والأسابيع بتصير ثلاثاء-ثلاثاء بينما Claude بيكتب tasks على `week_start` = أحد → ما بيظهروا.
- **Timezone change أثناء السفر**: `tz.setLocalLocation` بينعمل مرة بالـ `init` (`:94-101`). ما في handling لـ `ACTION_TIMEZONE_CHANGED`.

**قرار v2:** `lib/core/time/` فيه `Clock` (injectable) + `LocalDate` value type (year/month/day فقط، arithmetic بالـ UTC) + كل الـ keys تمر منه. اختبار DST إلزامي بـ CI (TZ=Africa/Cairo).

### 1.7 Notification reliability (Android 13–15)

| المحور | الوضع الحالي | المشكلة |
|---|---|---|
| POST_NOTIFICATIONS | مطلوبة فقط من زر بالإعدادات (`notifications_section.dart:86` → `settings_cubit.dart:85`). | على Android 13+ install جديد = **ولا تنبيه** لحد ما يلاقي الزر. لازم onboarding step بعد sign-in + حالة "مرفوض" بالإعدادات مع deep link لـ system settings. |
| Small icon | `'@mipmap/ic_launcher'` (`local_notification_scheduler.dart:82`). | أيقونة ملونة كـ small icon = مربع أبيض بالـ status bar. استخدم drawable monochrome (موجود `drawable/ic_launcher_monochrome.xml`، أو `ic_stat_yawmi` مخصص) + `res/raw/keep.xml` عشان R8 resource shrinking ما يحذفه. |
| Horizon | 7 أيام (`:34`) و`rescheduleAll` فقط عند فتح التطبيق/تغيير إعداد (`main.dart:48`). | لو ما انفتح التطبيق أسبوع، **كل** تنبيهات الصلاة والصباح بتوقف. الـ spec بيطلب "daily job". → `workmanager` periodic (24h) يعيد الجدولة + flush، وhorizon 14 يوم (≈ 5×14 + 30 = 100 alarm، تحت حد Android 500). |
| Exactness | `inexactAllowWhileIdle` للكل (`:37`). | بالـ Doze على Android 14/15 التنبيه ممكن يتأخر بشكل ملحوظ؛ لتنبيه صلاة هذا مش "a few minutes". → `SCHEDULE_EXACT_ALARM` (مش `USE_EXACT_ALARM` اللي Play بيقيّده) مع `canScheduleExactNotifications()` وfallback لـ inexact + شرح بالإعدادات. على Android 14+ هي denied by default للتطبيقات الجديدة. |
| Reboot / update | `ScheduledNotificationBootReceiver` مسجّل (جيد). | — |
| Notification tap | ما في `onDidReceiveNotificationResponse`. | الضغط على "ما سجلت يومك" ما بيفتح Today على التاريخ الصح. |
| 21:30 nag | `onDayLogged` بيلغيه؛ لو المستخدم رجّع كل شي لـ صفر ما بيرجع ينجدول. | ثانوي. |
| OEM battery killers | لا شيء. | صفحة "التنبيهات مش واصلة؟" فيها رابط لإعدادات battery optimization (بدون طلب `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` — Play بيقيّده). |
| Startup jank | `rescheduleAll` = ~50 platform-channel call على الـ main isolate مباشرة بعد أول frame (`main.dart:43-48`). | جدولها بعد `SchedulerBinding.addPostFrameCallback` + delay، أو خليها للـ workmanager. |

### 1.8 Performance (Today < 1s من الـ cache)

المسار الحالي: `LocalStore.init()` (يفتح **12 box بالتسلسل**، `local_store.dart:30-35`) → `Supabase.initialize` → `runApp` → `TodayCubit.load()` sync من الـ cache. منطقياً سليم، لكن:

1. **فتح الـ boxes بالتسلسل**: `Future.wait` أو lazy-open للـ boxes مش لازمة لأول frame (`roadmap` 345 item، `reviews`, `income`, `progress`).
2. **`LocalStore.values()` بيعمل `jsonDecode` للـ box كامل بكل نداء** (`:59-62`): `cachedForDate` (expenses) بيفك كل المصاريف من أول يوم مع كل تغيير يوم؛ Stats بيفك كل الأيام. بعد سنة = آلاف الـ decodes على المسار الحرج. → in-memory decoded cache مع invalidation على `box.watch()`، أو index box `expenses_by_date`.
3. **`google_fonts` runtime fetch** (`app_theme.dart:67`): أول تشغيل offline = font fallback + layout shift؛ وكل تشغيل بيعمل lookup. → bundle Readex Pro (subset عربي+لاتيني، 3 أوزان) و`GoogleFonts.config.allowRuntimeFetching = false`.
4. **`Supabase.initialize`** بيسبق `runApp`: لازم يتقاس بـ `--trace-startup` إنه ما بيستنى refresh الـ token لما يكون offline/الشبكة بطيئة. لو بيستنى → `runApp` قبله وخلي الـ router يستنى `authReady`.
5. **لا يوجد قياس**: أضف `integration_test` بيقيس time-to-first-meaningful-frame لـ Today (من `main` لأول frame فيه `PrayerRow`) ويفشل الـ CI لو > 1000ms على emulator مرجعي (budget مبدئي، مع tolerance).

### 1.9 Test coverage gaps

موجود: ~71 test case (cubits لـ today/week/roadmap/money/stats/settings، calculators، csv، amount parser، program calendar، page tests لـ today/week). جيد لـ domain/presentation.

**ناقص بالكامل** (وهو بالضبط المكان اللي فيه الـ bugs):
- `SyncQueue` (ترتيب، retry/drop، concurrency، persistence عبر restart).
- كل الـ `Supabase*Repository` (merge rules، pending gate، deletes). → fake `PostgrestClient` أو `supabase` local stack بالـ CI.
- `LocalStore` (`initForTest` موجود بس مش مستخدم بأي test).
- `Dates` + `ProgramCalendar` تحت `TZ=Africa/Cairo` عبر حدود DST.
- `LocalNotificationScheduler` (IDs، horizon، DST) عبر fake plugin.
- `AuthCubit`، router redirect.
- Golden tests: صفر. Accessibility (`meetsGuideline`): صفر. Integration/E2E: صفر.
- لا يوجد coverage report بالـ CI.

### 1.10 Security

- **RLS**: سياسات "own rows" صحيحة وتستخدم `(select auth.uid())` (أداء جيد). المشكلة الوحيدة الحقيقية هي `using (true)` للـ reference tables مع sign-up مفتوح (1.5).
- **Claude/service role**: الـ assistant اللي بيكتب `weekly_reviews`/`tasks` غالباً بيستخدم service-role (bypass RLS). وثّق هذا، وخلي الكتابة عبر RPC محدد (`claude_add_task`) بدل صلاحيات كاملة لو أمكن.
- **Secrets**: `env/*.json` gitignored (جيد)، `env/example.json` placeholders (جيد)، keystores gitignored (جيد). لكن **`CLAUDE.md` tracked بالـ repo العام** وفيه معرّفات المشروع وسياق شخصي؛ مش secret تقنياً (الـ RLS هي الحماية) بس بيسهّل الاستهداف ويتعارض مع "no personal data". → انقل الأجزاء الشخصية لملف gitignored (مثل `docs/CONTEXT.md` الموجود أصلاً).
- **Local data at rest**: Hive boxes غير مشفّرة + backup مفعّل افتراضياً (1.5). لبيانات مالية/دينية شخصية: `HiveAesCipher` بمفتاح من `flutter_secure_storage` أو على الأقل منع الـ backup.
- **Export**: `csv_export_service.dart:67-69` بيرجع للـ cache الجزئي بصمت لما الشبكة تفشل → المستخدم يظن إن الـ export كامل. + CSV formula injection لملاحظات تبدأ بـ `= + - @` (`csv_builder.dart`) — خطر منخفض (بياناته هو) بس سهل: prefix بـ `'`.
- **Dependency hygiene**: `permission_handler` بالـ `pubspec.yaml` **غير مستخدم** بأي ملف → احذفه (حجم + permissions merge).

### 1.11 Release readiness

| البند | الحالة | المطلوب |
|---|---|---|
| Signing | `signingConfig = debug` (`build.gradle.kts:40`). | upload keystore + `key.properties` (gitignored، موجود بالـ `.gitignore`) + Play App Signing. CI release job بياخد الـ keystore من GitHub secrets (base64). |
| Versioning | `1.0.0+1` ثابت. | `versionCode` من `github.run_number` أو tag؛ `versionName` من tag (`v2.0.0`). |
| R8 / minify | الافتراضي من Flutter Gradle plugin، بدون `proguard-rules.pro`. | تأكيد يدوي إن scheduled notifications (Gson) وsecure storage شغالين بالـ release؛ `keep.xml` لأيقونة التنبيه؛ `--obfuscate --split-debug-info` مع رفع symbols. |
| App size | فيه `permission_handler` بلا استخدام؛ Material icons font كامل لو icons مش const؛ google_fonts runtime. | AAB (Play بيعمل split per ABI)، حذف deps، bundled font subset، قياس بـ `flutter build appbundle --analyze-size` بالـ CI كـ artifact. |
| targetSdk | `flutter.targetSdkVersion` (حديث). compileSdk forced 37. | OK. راقب متطلبات Play السنوية. |
| Play policy | ناقص: **account deletion** (داخل التطبيق + رابط ويب)، privacy policy URL، Data safety form (auth email، health-ish data، financial data، اتصال Google Fonts لو بقي)، exact-alarm declaration لو استُخدم. | §6 migration لـ `delete_my_account()` + صفحة privacy بالـ README/GitHub Pages. |
| Crash reporting | لا يوجد. | `sentry_flutter` (self-hostable، PII scrubbing) أو Crashlytics — بشرط إعلانه بالـ Data safety. |
| Backup | غير مُعرّف. | `dataExtractionRules` (Android 12+) + `fullBackupContent`. |

---

## 2. Concrete bugs (file:line)

مرتبة حسب الخطورة. (S1 = فقدان/فساد بيانات أو ثغرة، S2 = سلوك خاطئ واضح، S3 = ثانوي)

| # | Sev | Location | الوصف | Fix مختصر |
|---|---|---|---|---|
| 1 | S1 | `lib/core/sync/sync_queue.dart:93-97` | كل `PostgrestException` = drop نهائي، يشمل JWT expired/5xx/429. | classifier + retry + dead-letter. |
| 2 | S1 | `supabase/migrations/20261205000100_init_schema.sql:98-99` + `sign_in_page.dart:110-113` | `roadmap_items`/`areas` مقروءة لأي authenticated + sign-up مفتوح → أي حدا بيقرأ الخطة الشخصية. | تعطيل sign-ups + owner-scoped policy (migration جديدة). |
| 3 | S1 | `lib/features/settings/presentation/settings_cubit.dart:117` | `clearAll()` بيمسح `sync_queue` → تسجيلات offline بتضيع عند sign-out. | flush + تحذير قبل المسح. |
| 4 | S1 | `lib/core/utils/dates.dart:45-46` (→ `program_calendar.dart:17`) | `inHours ~/ 24` مع DST مصر → رقم الأسبوع غلط كل أحد من مايو لأكتوبر 2027؛ tasks/reviews على الأسبوع الغلط. | فرق بالـ UTC dates. |
| 5 | S1 | `lib/features/today/data/supabase_day_repository.dart:59-61`, `lib/features/week/data/supabase_tasks_repository.dart:68-84` | Full-row upsert → يمسح تعديلات جهاز تاني/Claude (LWW على الـ row). | patches بالأعمدة المتغيرة فقط. |
| 6 | S2 | `supabase_day_repository.dart:39`, `supabase_expense_repository.dart:43`, `supabase_tasks_repository.dart:35`, `supabase_roadmap_repository.dart:57` | `pendingCount > 0` global: op عالق واحد بيوقف كل الـ refreshes. | per-key pending. |
| 7 | S2 | `lib/core/sync/sync_queue.dart:48-60` | enqueue أثناء flush → الـ op بيستنى لحد الـ trigger الجاي (≤60s). | `_dirty` flag + loop. |
| 8 | S2 | `lib/core/sync/sync_queue.dart:49` | ترتيب الـ ops معتمد على wall clock → تغيير الساعة يقلب delete/upsert. | monotonic counter. |
| 9 | S2 | `lib/features/money/data/supabase_money_repository.dart:63-85` | merge-only: الحذف من أي مكان تاني ما بيوصل للـ cache أبداً. | soft-delete + delta sync، أو replace-in-range ناقص pending ids. |
| 10 | S2 | `lib/features/today/presentation/today_cubit.dart:244`, `lib/features/money/presentation/money_cubit.dart:56` | `createdAt` local بدون offset → مخزّن ساعتين/ثلاثة بالمستقبل؛ ترتيب القوائم بيتلخبط بعد refresh. | `.toUtc()` / converter. |
| 11 | S2 | `lib/features/settings/presentation/widgets/notifications_section.dart:86` + `settings_cubit.dart:85` | POST_NOTIFICATIONS بس من زر بالإعدادات → Android 13+ بلا تنبيهات افتراضياً. | onboarding permission step. |
| 12 | S2 | `lib/features/notifications/data/local_notification_scheduler.dart:34`, `lib/main.dart:48` | horizon 7 أيام بدون background job → التنبيهات بتوقف لو ما انفتح التطبيق أسبوع. | workmanager daily + 14 يوم. |
| 13 | S2 | `lib/features/notifications/data/local_notification_scheduler.dart:82` | small icon = launcher ملوّن → مربع أبيض. | monochrome drawable + keep.xml. |
| 14 | S2 | `lib/features/today/presentation/today_cubit.dart:125-133` | `tick()` بيحدّث `today` بس مش `date`/prayer times/week → Today مفتوح عبر منتصف الليل بيضل يعرض ويعدّل امبارح؛ وما في refresh عند resume (`app.dart:39-41` بس flush). | day-rollover handling + refresh on resume. |
| 15 | S2 | `money_page.dart:23`, `stats_page.dart:20` (داخل `StatefulShellRoute.indexedStack`) | Money/Stats بيعملوا load مرة وحدة → مصروف من Today ما بيبين بالفلوس لحد pull-to-refresh؛ تغيير program start/city ما بيوصل لـ Today/Week. | reactive repos (`watch`). |
| 16 | S2 | `lib/features/settings/presentation/widgets/program_section.dart:16` | Program start بيقبل أي يوم مش بس أحد → week_start ما بيطابق مهام Claude. | `selectableDayPredicate: weekday == sunday`. |
| 17 | S2 | `lib/main.dart:25-26` + `android/app/src/main/AndroidManifest.xml:10-13` | الـ session مش بـ secure storage (عكس التعليق)، وbackup مفعّل افتراضياً → tokens + بيانات Hive بتطلع بالـ cloud backup. | secure LocalStorage + backup rules. |
| 18 | S3 | `lib/core/utils/dates.dart:27`, `program_calendar.dart:51,54`, `local_notification_scheduler.dart:122,217,232` | `Duration(days:)` عبر DST → يوم غلط ليلة التغيير / يوم تنبيهات مكرر وناقص. | `DateTime(y,m,d+n)`. |
| 19 | S3 | `lib/features/today/data/supabase_day_repository.dart:23` (+ expense `:23`, money `:25`, stats `:34`, export `:60`) | `userId ?? ''` → writes بـ `user_id=''` بتنرفض وتنحذف بصمت. | throw / guard. |
| 20 | S3 | `lib/features/roadmap/data/supabase_roadmap_repository.dart:59-62` | `clear` ثم `putAll` غير atomic. | putAll ثم delete للمفاتيح الزائدة. |
| 21 | S3 | `lib/features/export/data/csv_export_service.dart:67-69` | fallback صامت لـ cache جزئي. | إظهار "export جزئي (offline)". |
| 22 | S3 | `lib/core/storage/local_store.dart:59-62` | `values()` بيفك الـ box كامل بكل نداء (مسار Today). | decoded cache / index. |
| 23 | S3 | `pubspec.yaml` (`permission_handler`) | dependency غير مستخدمة. | حذف. |
| 24 | S3 | `android/app/build.gradle.kts:40` | release موقّع بـ debug key. | upload keystore. |

---

## 3. Design-system implementation plan (Flutter)

### 3.1 المبادئ
- **Tokens أولاً، components ثانياً، screens آخراً.** ما في widget بـ `features/` بيكتب لون/مسافة/radius/مدة حركة كرقم.
- **Semantic tokens** (`surfaceRaised`, `inkMuted`, `prayerDone`) فوق **primitive palette** (`teal700`, `sand50`). الهوية الجديدة (من مستندات الـ brand) بتغيّر الـ primitives فقط.
- **RTL-first**: كل padding بـ `EdgeInsetsDirectional`، icons اتجاهية بـ `Directionality`-aware، والأرقام عبر formatter واحد.
- **Material 3 كأساس** (ColorScheme + component themes) والـ ThemeExtensions للي M3 ما بيغطيه.

### 3.2 Token ThemeExtensions

الملفات: `lib/core/design_system/tokens/`

```
tokens/
  palette.dart          // primitives (const Colors) — light/dark ramps + area colors
  yawmi_colors.dart     // ThemeExtension<YawmiColors> (semantic)
  yawmi_spacing.dart    // ThemeExtension<YawmiSpacing>
  yawmi_radii.dart      // ThemeExtension<YawmiRadii>
  yawmi_type.dart       // ThemeExtension<YawmiType> (Arabic-tuned text styles + numeric styles)
  yawmi_elevation.dart  // ThemeExtension<YawmiElevation> (shadows/tonal levels)
  yawmi_motion.dart     // ThemeExtension<YawmiMotion> (durations + curves, reduced-motion aware)
  tokens.dart           // barrel + BuildContext extension
```

نموذج (مختصر):

```dart
@immutable
class YawmiColors extends ThemeExtension<YawmiColors> {
  const YawmiColors({
    required this.bg, required this.surface, required this.surfaceRaised,
    required this.ink, required this.inkMuted, required this.line,
    required this.brand, required this.onBrand, required this.accent,
    required this.success, required this.warning, required this.danger,
    required this.prayerDone, required this.prayerNext, required this.prayerPending,
  });
  final Color bg, surface, surfaceRaised, ink, inkMuted, line,
      brand, onBrand, accent, success, warning, danger,
      prayerDone, prayerNext, prayerPending;

  /// Area colors come from `areas.color` but are normalised for contrast here.
  Color area(String? hex, {bool muted = false}) => /* contrast-adjusted */;

  @override
  YawmiColors copyWith({Color? bg /* … */}) => /* … */;

  @override
  YawmiColors lerp(YawmiColors? other, double t) {
    if (other == null) return this;
    return YawmiColors(bg: Color.lerp(bg, other.bg, t)!, /* … every field */);
  }
}

@immutable
class YawmiSpacing extends ThemeExtension<YawmiSpacing> {
  const YawmiSpacing({this.x1 = 4, this.x2 = 8, this.x3 = 12, this.x4 = 16,
      this.x5 = 20, this.x6 = 24, this.x8 = 32, this.screen = 16, this.minTouch = 48});
  // lerp: spacing doesn't animate between themes → return t < .5 ? this : other
}

@immutable
class YawmiMotion extends ThemeExtension<YawmiMotion> {
  const YawmiMotion({this.fast = const Duration(milliseconds: 120),
      this.base = const Duration(milliseconds: 220), this.slow = const Duration(milliseconds: 360),
      this.standard = Curves.easeOutCubic, this.emphasized = Curves.easeInOutCubicEmphasized});
  /// Respect MediaQuery.disableAnimations / accessibleNavigation.
  Duration resolve(BuildContext c, Duration d) =>
      MediaQuery.disableAnimationsOf(c) ? Duration.zero : d;
}

extension YawmiTokensX on BuildContext {
  YawmiColors get colors => Theme.of(this).extension<YawmiColors>()!;
  YawmiSpacing get space => Theme.of(this).extension<YawmiSpacing>()!;
  YawmiRadii get radii => Theme.of(this).extension<YawmiRadii>()!;
  YawmiType get type => Theme.of(this).extension<YawmiType>()!;
  YawmiElevation get elevation => Theme.of(this).extension<YawmiElevation>()!;
  YawmiMotion get motion => Theme.of(this).extension<YawmiMotion>()!;
}
```

- **Typography**: Readex Pro bundled (`assets/fonts/`), أوزان 400/500/700. `YawmiType` فيه `displayNumber` (للمبالغ والعدادات، `FontFeature.tabularFigures()`)، `title`, `body`, `label`, `caption` مع `height` مضبوط للعربي (≈1.35–1.5). اختبار بـ textScaler 1.3 و2.0.
- **Elevation**: tonal (surface tint levels 0–3) + shadow واحد ناعم للـ sheets/FAB. ما في `elevation: n` خام بالـ features.
- **Theme assembly**: `lib/core/theme/app_theme.dart` بيبني `ColorScheme` من `YawmiColors` ويضيف `extensions: [...]` ويضبط component themes (Card, FilledButton, Chip, NavigationBar, BottomSheet, SnackBar, InputDecoration) من الـ tokens، فـ Material widgets العادية بتطلع صح حتى قبل الـ migration.

### 3.3 Component library: `lib/core/design_system/components/`

| Component | ملف | ملاحظات |
|---|---|---|
| `YButton` (primary / tonal / ghost / danger, sizes md/lg, loading, icon leading/trailing) | `buttons/y_button.dart` | min 48dp، haptic اختياري، `Semantics` جاهز. |
| `YIconButton` | `buttons/y_icon_button.dart` | tooltip إلزامي (a11y). |
| `YCard` / `YSectionCard` (title, trailing, padding token, tappable, area accent stripe) | `surfaces/y_card.dart` | يحل محل `SectionCard` (`core/widgets/state_views.dart:78`). |
| `YChip` (filter / choice / action / status 3-state) | `chips/y_chip.dart` | `StatusChip` الحالي بالـ roadmap ينتقل هنا. |
| `YStepper` (−/value/+، long-press repeat، step، min/max، unit label) | `inputs/y_stepper.dart` | يحل محل `CountStepper` بالـ today. |
| `YToggleTile`, `YSegmented` | `inputs/` | Gym toggle، EGP/USD. |
| `YAmountField` (أرقام عربية/لاتينية، parser من `amount_parser.dart`) | `inputs/y_amount_field.dart` | |
| `YTimeButton` (عرض + picker) | `inputs/y_time_button.dart` | sleep/wake. |
| `YSheet` (`showYSheet` helper، drag handle، keyboard-safe، title/actions) | `overlays/y_sheet.dart` | add task / add income / quick expense v2. |
| `YDialog`, `YSnack` (مع undo) | `overlays/` | |
| `YListRow` (leading icon/avatar، title، subtitle، trailing value، swipe-to-delete) | `lists/y_list_row.dart` | expense/income/task rows. |
| `YSectionHeader` | `lists/` | |
| `YEmptyState`, `YErrorState`, `YLoadingState` / `YSkeleton` | `states/` | يحل محل `LoadingView/ErrorView/EmptyView`. |
| `YProgressRing`, `YProgressBar` | `data/` | من `week/progress_ring.dart`. |
| `YStatTile` | `data/` | من `stats/stat_tile.dart`. |
| Chart wrappers: `YBarChart`, `YLineChart`, `YSparkline` (فوق fl_chart: ألوان/خطوط/RTL axis/tooltips من tokens، empty state مدمج) | `charts/` | ما في feature بيستورد `fl_chart` مباشرة بعد الـ migration. |
| `YPrayerChip` / `YSunMark` (هوية الشمس والأفق) | `brand/` | `YawmiMark` الحالي ينتقل. |
| `YAppBar`, `YScaffold` (safe areas، pull-to-refresh، max width للتابلت) | `layout/` | |
| Formatters: `formatMoney`, `formatNumber` (arNum)، `formatClock`, `formatDate` | `lib/core/design_system/format/` | يجمع `digits.dart`, `today_format.dart`, `money_format.dart`. |

قواعد: كل component **stateless قدر الإمكان**، بياخد data + callbacks (ما بيعرف cubits)، عنده `Semantics`، وعنده golden test + widgetbook-style "gallery" page (debug only: `/_gallery` route).

### 3.4 Migration تدريجي (strangler)

1. **M-DS-0**: tokens + theme wiring. التطبيق شكله بيتغير "مجاناً" عبر component themes بدون لمس الشاشات.
2. **M-DS-1**: components + gallery + goldens. `core/widgets/state_views.dart` يصير shims بتستدعي الـ components الجديدة (`@Deprecated`) فالشاشات القديمة ما بتنكسر.
3. **M-DS-2**: شاشة شاشة بالترتيب: Today → Week → Money → Stats → Roadmap → Settings → Sign-in. كل شاشة PR مستقل مع golden قبل/بعد.
4. **Guardrail بالـ CI**: سكربت `tool/check_ds_usage.dart` (أو grep) بيفشل لو ملف داخل `lib/features/**/presentation/` (غير موجود بـ allowlist الـ legacy) فيه `Color(0x`, `BorderRadius.circular(`, `EdgeInsets.all(<literal>`, `fontWeight:`, `Duration(milliseconds:`، أو `import 'package:fl_chart`. الـ allowlist بتصغر مع كل شاشة لحد ما تفضى. (حالياً: ~60 `EdgeInsets`, 25 `BorderRadius.circular`, 84 `SizedBox` spacing, 26 `fontWeight` بالـ features.)
5. **M-DS-3**: حذف الـ shims والـ allowlist.

### 3.5 Golden tests

- Package: **`alchemist`** (CI-friendly goldens، بيستبدل النص بـ blocks على CI وبيعمل goldens حقيقية محلياً) — بديل لـ `golden_toolkit` المتوقف.
- `test/flutter_test_config.dart`: تحميل Readex Pro المضمّن عبر `FontLoader` عشان النص العربي يطلع حقيقي بالـ goldens المحلية.
- مصفوفة لكل component: `{light, dark} × {textScale 1.0, 1.3, 2.0} × RTL` + states (enabled/disabled/loading/error).
- Screen goldens: Today بحالات (فاضي، نص يوم، يوم كامل، offline banner، dark).
- Goldens بتشتغل على Linux بالـ CI فقط (`--tags golden`) والـ baselines بتتولّد على CI-image ثابت لتجنب اختلاف الـ rendering بين Windows وLinux.
- إضافة `expectLater(tester, meetsGuideline(androidTapTargetGuideline))` و`textContrastGuideline` لكل screen test.

---

## 4. v2 technical roadmap

### 4.1 شو ينعمل refactor أولاً (بالترتيب)

**P0 — correctness قبل أي UI (أسبوع 1)**
1. `lib/core/time/` (`Clock`, `LocalDate`) + إصلاح DST (#4, #18) + `@UtcDateTimeConverter` (#10).
2. SyncQueue v2: classifier، dead-letter box، monotonic order، `_dirty` loop، per-key pending، coalescing، patch ops (#1, #5–#8).
3. Sign-out آمن (#3)، guard لـ `userId` (#19).
4. Supabase: تعطيل sign-ups بالـ dashboard + migrations §6 (owner-scoped roadmap، updated_at/deleted_at، delete account).
5. Notifications: permission onboarding، monochrome icon، workmanager daily job، horizon 14، exact-alarm opt-in (#11–#13).
6. Backup rules + secure session storage (#17).

**P1 — architecture تمهيداً للـ redesign (أسبوع 1–2، بالتوازي مع tokens)**
1. **Reactive repositories**: كل repository بيعرض `Stream<T> watch…()` مبني على `Box.watch()` + decoded in-memory cache. الـ cubits تشترك بدل `load()` مرة وحدة → يحل #15 و#22.
2. **`OfflineCollection<T>`** helper (cache + enqueue + delta pull + pending rules) بيستخدمه day/expense/income/tasks/progress → يشيل الـ duplication.
3. **`DayRolloverService`** (يسمع lifecycle + timer عند منتصف الليل و05:00 logical) → Today/Week/notifications بيتحدّثوا (#14).
4. نقل `profile` + `areas` لـ `lib/core/program/`؛ labels enum موحّدة؛ `LocalNotificationScheduler` بياخد dependencies صريحة بدل `GetIt`.
5. `go_router`: route لـ notification deep links (`/today?date=…`)، onboarding route، `/_gallery` debug.

**P2 — design system ثم الشاشات** (§3.4).

**P3 — features جديدة**: home-screen widget، تخصيص العادات (habits generic)، weekly summary، إلخ — حسب مستندات الـ product (01–04).

### 4.2 Packages مقترحة

| Package | السبب | ملاحظات/مخاطر |
|---|---|---|
| `home_widget` | widget على الشاشة الرئيسية: تسجيل صلاة/مصروف بدون فتح التطبيق (بالـ spec). | يحتاج Kotlin `AppWidgetProvider` + background callback بيكتب على Hive + SyncQueue؛ لازم الـ queue يكون آمن من isolate تاني (Hive box واحد مفتوح من isolate واحد → استخدم `IsolateNameServer`/أو اكتب op لـ file ثم الـ app يدمجه). |
| `workmanager` | daily reschedule للتنبيهات + flush للـ queue بالخلفية. | Android فقط حالياً؛ اختبر مع Doze. |
| `flutter_secure_storage` | تخزين الـ Supabase session ومفتاح تشفير Hive. | |
| `phosphor_flutter` (مفضّل) أو `lucide_icons_flutter` | هوية بصرية أنعم من Material icons؛ Phosphor فيه أوزان (regular/fill/duotone) مناسبة لحالات selected/unselected بالـ nav والصلوات. | استخدم `const` IconData عشان icon tree-shaking يشتغل؛ راجع mirroring للأيقونات الاتجاهية بـ RTL. |
| `animations` (Flutter team) | Material motion: `FadeThroughTransition` بين التابات، `SharedAxis` للـ drill-down (roadmap → area)، `OpenContainer` للـ cards → sheets. | خفيف ورسمي. |
| `flutter_animate` | micro-interactions تصريحية (تعبئة زر الصلاة، عدّاد، confetti بسيط عند إكمال 5/5). | لازم يحترم `YawmiMotion.resolve` (reduced motion). |
| Haptics | `HapticFeedback` المدمج (selectionClick للـ stepper، lightImpact للـ toggle، mediumImpact للحفظ) عبر `YHaptics` wrapper. | ما في داعي لـ package خارجي بالبداية. |
| `skeletonizer` | loading states من نفس الـ layout بدل spinners. | Today ما بيحتاجه (cache sync)، مفيد لـ Week/Stats أول تشغيل. |
| `alchemist` (dev) | golden tests. | §3.5 |
| `integration_test` (SDK) + اختياري `patrol` | E2E + قياس startup + منح permissions بالـ emulator. | patrol بيسهّل system dialogs (notification permission). |
| `sentry_flutter` | crash/error reporting مع PII scrubbing. | اعلانه بالـ Data safety؛ opt-in. |
| `connectivity_plus` | trigger للـ flush فور رجوع الشبكة. | مش بديل عن retry. |
| `flutter_launcher_icons`, `flutter_native_splash` (dev) | الهوية الجديدة. | إعادة توليد فقط. |
| **حذف**: `permission_handler` | غير مستخدم. | |
| **ما ننصح فيه الآن**: `drift`/sqlite | queries أقوى بس `sqlite3` native build hooks ممكن يرجعوا مشكلة MSVC على Windows (نفس سبب pin الـ `hive_ce_flutter`). | ابقَ على hive_ce + indices + watch لـ v2. |

> تذكير بالـ pins: `google_fonts ^8` و`hive_ce_flutter <2.5` بيضلوا. لو انعمل bundle للخط، `google_fonts` ممكن يُحذف كلياً (أنظف وأوفر).

### 4.3 CI improvements (`.github/workflows/`)

1. `dart format --output=none --set-exit-if-changed lib test`.
2. بعد `build_runner`: `git diff --exit-code` (الملفات المولّدة committed لازم تطابق).
3. `flutter test --coverage` + رفع `lcov` كـ artifact + حد أدنى تدريجي (مثلاً 60% → 75%) على `lib/core/**` و`lib/features/*/domain/**`.
4. Job منفصل `TZ=Africa/Cairo flutter test --tags tz` لاختبارات DST.
5. Golden job (Linux، `--tags golden`)، يرفع الـ failures كـ artifact.
6. DS guardrail script (§3.4).
7. `flutter build appbundle --release --dart-define-from-file=env/example.json --analyze-size` (بدون signing بالـ PR) لاكتشاف أخطاء R8 + تقرير الحجم.
8. Secret scanning (`gitleaks`) على كل PR — مهم لأن الـ repo عام.
9. `dependabot.yml` (pub + github-actions) أسبوعي.
10. Supabase: `supabase db lint` + اختبار الـ migrations على local stack (`supabase start` + `supabase db reset`) + pgTAP tests للـ RLS (مستخدم A ما بيشوف rows مستخدم B؛ anon ما بيقرأ roadmap).
11. Release workflow على tag `v*`: يوقّع من secrets، `versionCode = run_number`، `--obfuscate --split-debug-info`، يرفع AAB لـ Play internal track (يدوي الموافقة).
12. Integration test على Android emulator (`reactivecircus/android-emulator-runner`) ليلي: startup budget لـ Today + تدفق sign-in → log prayer → offline → online.

---

## 5. تفاصيل تصميمية مختارة

### 5.1 SyncQueue v2 (عقد مقترح)

```dart
sealed class SyncOp { String get table; String get key; } // key = "days:2027-05-02" / "expenses:<uuid>"
final class PatchOp extends SyncOp { Map<String, Object?> keys; Map<String, Object?> changes; }
final class DeleteOp extends SyncOp { Map<String, Object> match; bool soft; }

abstract interface class SyncQueue {
  Future<void> enqueue(SyncOp op);          // coalesces with a pending op on the same key
  Future<void> flush();                     // loops until empty or a retryable failure
  bool isPending(String table, String key);
  Set<String> pendingKeys(String table);
  Stream<SyncStatus> get status;            // pending count, last error, dead letters
  List<DeadLetter> deadLetters();           // shown in Settings with "retry / discard"
}
```

- Order: `seq` monotonic محفوظ بـ `meta` box.
- Retry policy: exponential backoff (2s → 5m) + jitter؛ 401/PGRST301 → `auth.refreshSession()` ثم retry مرة.
- Reject (dead-letter): 23xxx, 22xxx, 42501, 400 schema errors.
- Patches: `days` بيبعت `{user_id, date, <changed cols>}` مع `onConflict: user_id,date` → field-level LWW.

### 5.2 Delta pull
كل جدول مملوك للمستخدم: `select * where user_id = me and updated_at > :cursor order by updated_at limit 500` (يحتاج migration §6)، يطبّق rows غير pending، ويحذف محلياً اللي `deleted_at is not null`. الـ cursor per table بالـ `meta` box. هذا بيخلي Today/Money/Stats يقرأوا من cache كامل ومحدّث بدل pull لكل شاشة.

---

## 6. Schema changes (NEW migration files only — لا تعديل على القديم، ولا تطبيق الآن)

> الأسماء مقترحة بعد آخر ملف موجود (`20261205000400_…`). كل ملف idempotent قدر الإمكان (`if not exists`). المراجعة والتطبيق قرار صاحب المشروع.

| ملف مقترح | المحتوى |
|---|---|
| `supabase/migrations/20261212000100_sync_columns.sql` | إضافة `updated_at timestamptz not null default now()` لـ `expenses`, `income`, `tasks`, `profiles`, `weekly_reviews`؛ `deleted_at timestamptz` لـ `expenses`, `income`, `tasks`؛ triggers `touch_updated_at` عليهم (الـ function موجودة)؛ indexes `(user_id, updated_at)` لكل جدول مستخدم + `income(user_id, date)` (ناقص حالياً). |
| `supabase/migrations/20261212000200_reference_data_owner_scope.sql` | `alter table roadmap_items add column owner_id uuid references auth.users(id)`؛ backfill للخطة الحالية؛ `drop policy "roadmap readable"` واستبدالها بـ `using (owner_id is null or owner_id = (select auth.uid()))` (null = محتوى عام مستقبلاً). نفس الفكرة اختيارياً لـ `areas`. **مع** تعطيل sign-ups من الـ dashboard. |
| `supabase/migrations/20261212000300_delete_account.sql` | `create function public.delete_my_account() returns void language plpgsql security definer set search_path = ''` تحذف `auth.users where id = auth.uid()` (الـ cascade بيمسح الباقي)؛ `revoke all … from public, anon; grant execute … to authenticated`. (شرط Play.) |
| `supabase/migrations/20261212000400_data_sanity_checks.sql` | checks معقولة: `quran_pages <= 604`, `focus_sessions <= 48`, `english_minutes <= 1440`, `char_length(note) <= 2000` على الجداول اللي فيها note. (`not valid` ثم `validate` لتجنب lock طويل.) |
| `supabase/migrations/20261212000500_profile_week_start_guard.sql` | trigger/check إن `program_start` يوم أحد (`extract(dow from program_start) = 0`) — يطابق إصلاح #16 بالـ client. |
| `supabase/migrations/20261212000600_realtime_publication.sql` (اختياري) | `alter publication supabase_realtime add table public.tasks, public.weekly_reviews;` عشان مهام/مراجعة Claude يوم الجمعة تظهر فوراً. |
| `supabase/migrations/20261219000100_habits_generic.sql` (مشروط بمستندات الـ product) | لو v2 فيه عادات قابلة للتخصيص: `habit_definitions(id, user_id, key, name_ar, kind count|bool|duration, step, target, area_id, sort, archived_at, updated_at)` + `habit_logs(user_id, habit_id, date, value numeric, updated_at, primary key(user_id, habit_id, date))` + RLS own rows. أعمدة `days` الحالية بتضل للتوافق مع Claude والـ export، ويُنقل الجديد للجدول العام بدل إضافة أعمدة لـ `days` كل مرة. |
| `supabase/migrations/20261219000200_claude_write_rpc.sql` (اختياري) | `claude_add_task(...)`, `claude_upsert_review(...)` security definer بصلاحيات ضيقة، بدل اعتماد الـ assistant على service role كامل. |

---

## 7. Work breakdown: workstreams متوازية

**قاعدة الملكية:** كل path له owner واحد. أي workstream بيحتاج تغيير بملف مش إله → issue للـ owner. الملفات المشتركة الحساسة (`pubspec.yaml`, `pubspec.lock`, `lib/main.dart`, `lib/core/di/injection.dart`) إلها owner واحد، والتغييرات عليها بتنعمل بـ **Phase 0** مرة وحدة.

### Phase 0 (تسلسلي، يوم واحد) — يفتح الطريق للتوازي
- **WS-I** يعمل "deps PR": كل الـ packages الجديدة (§4.2) + حذف `permission_handler` + `flutter: fonts:` لـ Readex Pro + `assets/fonts/`.
- **WS-C** يعمل "contracts PR": تواقيع الـ interfaces الجديدة (`watch…()` streams، `SyncQueue` v2 API، `Clock`/`LocalDate`) مع implementations مؤقتة تلف القديم، عشان WS-E/F/G يبرمجوا ضدها.
- **WS-H** يسجّل placeholders بالـ DI والـ router للـ routes الجديدة (onboarding، gallery، deep links).

### الـ workstreams

| WS | الاسم | يملك (paths) | يعتمد على | Phase |
|---|---|---|---|---|
| **WS-A** | Tokens & theme | `lib/core/design_system/tokens/**`, `lib/core/theme/**`, `assets/fonts/**`, `test/design_system/tokens/**` | Phase 0 (fonts بالـ pubspec)، مستندات الـ brand | 1 |
| **WS-B** | Component library + goldens | `lib/core/design_system/components/**`, `lib/core/design_system/format/**`, `lib/core/design_system/design_system.dart`, `lib/core/design_system/gallery/**`, `lib/core/widgets/**` (shims)، `lib/core/l10n/digits.dart`, `test/design_system/**` (عدا tokens)، `test/flutter_test_config.dart`, `tool/check_ds_usage.dart` | WS-A | 2 |
| **WS-C** | Data, sync, time, schema | `lib/core/sync/**`, `lib/core/storage/**`, `lib/core/utils/**`, `lib/core/time/**` (جديد)، `lib/core/program/**`, `lib/core/models/**`, `lib/core/prayer/**`, `lib/features/{today,week,roadmap,money,stats,profile,export}/{data,domain}/**`, `lib/features/{today,week,roadmap,money,stats,export}/*_injection.dart`, `supabase/migrations/2026121*` (جديدة فقط)، `supabase/tests/**` (pgTAP)، `test/core/**`, `test/features/*/{data,domain}/**` | Phase 0 | 1 |
| **WS-D** | Notifications, background, home widget, Android platform | `lib/features/notifications/**`, `lib/features/home_widget/**` (جديد)، `lib/core/background/**` (workmanager dispatcher، جديد)، `lib/core/l10n/notifications_strings.dart`, `android/app/src/main/**` (manifest، res، kotlin، xml backup rules، widget provider)، `test/features/notifications/**`, `test/features/home_widget/**` | Phase 0؛ WS-C contracts (SyncQueue من isolate تاني) | 1 |
| **WS-E** | Today screen v2 | `lib/features/today/presentation/**`, `lib/core/l10n/today_strings.dart`, `test/features/today/presentation/**` (+ نقل `today_cubit_test.dart`, `today_page_test.dart` لهون) | WS-B (buttons, cards, stepper, chips, sheet, list row)، WS-C contracts | 3 |
| **WS-F** | Week + Roadmap v2 | `lib/features/week/presentation/**`, `lib/features/roadmap/presentation/**`, `lib/core/l10n/{week,roadmap}_strings.dart`, `test/features/{week,roadmap}/presentation/**` | WS-B، WS-C | 3 |
| **WS-G** | Money + Stats + Settings + Export UI | `lib/features/{money,stats,settings}/presentation/**`, `lib/features/settings/settings_injection.dart`¹, `lib/core/l10n/{money,stats,settings}_strings.dart`, `test/features/{money,stats,settings}/presentation/**` | WS-B (chart wrappers خصوصاً)، WS-C، WS-D (permission/exact-alarm status API للإعدادات) | 3 |
| **WS-H** | App shell, auth, onboarding | `lib/main.dart`, `lib/app.dart`, `lib/core/router/**`, `lib/core/di/injection.dart`, `lib/features/auth/**`, `lib/features/onboarding/**` (جديد: permissions، exact alarms، battery tips)، `lib/core/l10n/strings_ar.dart`, `test/app/**`, `test/features/auth/**`, `integration_test/**` | Phase 0؛ WS-B لاحقاً لإعادة تصميم sign-in | 1 → 3 |
| **WS-I** | CI, release, deps, docs | `.github/**`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `build.yaml`, `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `android/build.gradle.kts`, `android/gradle.properties`, `android/settings.gradle.kts`, `env/example.json`, `tool/ci/**`, `README.md`, `docs/TODO.md` | لا شيء (Phase 0 أولاً) | 0 → 1 |

¹ `settings_injection.dart` فقط مع WS-G (Settings ما عنده data layer). ملفات `*_injection.dart` لـ money/stats/today/week/roadmap/export **مملوكة لـ WS-C** لأنه هو اللي بيغيّر constructors الـ repos؛ أي WS واجهة بيحتاج تسجيل cubit جديد بيطلبه من WS-C عبر issue.

### الترتيب والاعتماديات

```mermaid
flowchart LR
  P0[Phase 0: WS-I deps PR + WS-C contracts PR + WS-H route/DI placeholders]
  P0 --> A[WS-A tokens]
  P0 --> C[WS-C data/sync/time/schema]
  P0 --> D[WS-D notifications/android]
  P0 --> H1[WS-H shell/auth/onboarding]
  P0 --> I[WS-I CI/release]
  A --> B[WS-B components + goldens]
  B --> E[WS-E Today]
  B --> F[WS-F Week+Roadmap]
  B --> G[WS-G Money/Stats/Settings]
  C --> E
  C --> F
  C --> G
  D --> G
  B --> H2[WS-H sign-in/onboarding visuals]
```

- **Critical path**: Phase 0 → WS-A → WS-B (core: card, button, stepper, chip, list row, states) → WS-E (Today). WS-B يسلّم على دفعتين: (1) الأساسيات اللي Today بيحتاجها، (2) charts/sheets/rings.
- **WS-C P0 fixes** (DST، sync classifier، sign-out) لازم يندمجوا **قبل** أي release حتى لو الـ redesign متأخر — ممكن يطلعوا كـ v1.1.
- **Merge discipline**: PR صغيرة، كل WS على branch `ws-x/<topic>`؛ CI (format، analyze، tests، goldens، DS guardrail) أخضر قبل الدمج؛ أي تغيير بـ contract من WS-C → PR منفصل بـ label `contract-change` ومراجعة من WS المستهلك.
- **Definition of done لكل شاشة**: يستخدم DS فقط (guardrail نظيف)، goldens light/dark/textScale، a11y guidelines، cubit tests، شغّال offline، وToday startup budget < 1s بالـ integration test.

---

## 8. أعلى 5 مخاطر (للتلخيص)

1. **فقدان بيانات صامت بالـ sync** (`sync_queue.dart:93-97` drop لأي PostgrestException؛ `settings_cubit.dart:117` بيمسح الـ queue عند sign-out؛ full-row LWW).
2. **الخطة الشخصية مقروءة لأي مستخدم جديد** (`using (true)` + sign-up مفتوح).
3. **DST مصر** يكسر رقم الأسبوع كل أحد صيفاً (`dates.dart:45-46`) + timestamps مخزّنة بالمستقبل (`today_cubit.dart:244`, `money_cubit.dart:56`).
4. **التنبيهات غير موثوقة على Android 13–15**: ما في طلب permission تلقائي، أيقونة غلط، horizon 7 أيام بلا background job، inexact للصلاة.
5. **غير جاهز للـ Play Store**: debug signing، لا حذف حساب، backup للـ tokens والبيانات، لا privacy/Data safety، dependency غير مستخدمة.
