# CDL Pro — первичное ревью от 26 декабря 2026

REVIEW остаётся открытым. Исходный коммит `5756a07`, приложение 1.0.22+45. До работы в дереве уже были изменённый pubspec.lock, AGENTS.md и assets/design/. Они сохранены. Данные и настройки Firebase не менялись.

## Разделение CDLTestsBloc

Блок сократился с 404 до 237 строк. Он управляет событиями, активной попыткой и переходами между состояниями. Данные загруженной попытки находятся в QuizLoadedState. Репозиторий подключён через GetIt в d_injection.dart.

| Компонент | Ответственность |
| --- | --- |
| lib/domain/repositories/quiz_progress_repository.dart | Контракт хранения, неизменяемый снимок ответов, ключ попытки и прежняя формула ID |
| lib/data/impl/quiz_progress_repository_impl.dart | Чтение локального кеша и Firestore, сохранение, очистка |
| lib/core/constants/quiz_collections.dart | Имена четырёх коллекций для SettingsBloc и репозитория |
| lib/presentation/blocs/cdl_tests_bloc/quiz_timer.dart | Один источник тиков, пауза, восстановление, освобождение ресурсов |
| lib/domain/models/quiz_score.dart | Процент, порог 90% и список ошибок |
| lib/presentation/pages/home/quiz | QuizPage инициирует загрузку через useEffect. В widgets изменены build_progress_indicator.dart, next_back_buttons.dart и progress_bar.dart |

Ключ хранения привязан к пользователю, категории, языку и попытке при открытии. При смене UID сохранение и сброс старой попытки блокируются. Запоздалое чтение не подменяет новую попытку. Блок сохраняет ответы и переходы самостоятельно. Повтор того же ответа игнорируется. Завершение раньше считало пропуски верными в диалоге, теперь диалог применяет прежнюю формулу BLoC, где они входят в число ошибок. В разбор включаются только явно ошибочные ответы.

Серверный формат, старые ключи SharedPreferences и данные в Firestore не менялись. Путь прогресса имеет вид collection/uid/collection/quizId, каталог расположен в поле chapters отдельного документа верхнего уровня. Старый ключ по hashCode остаётся до согласованной миграции. Код не проверяет серверные права доступа и не решает конфликты одновременного редактирования на разных устройствах.

Тесты находятся в test/cdl_tests_bloc_test.dart, test/quiz_progress_test.dart, test/quiz_progress_repository_test.dart. В test/review_test.dart изменено создание блока. Сценарии проверяются на тестовых данных, без отправки реальных ответов.

После разделения прошли 35 тестов, сборки debug APK и iOS Simulator, git diff --check. Анализатор вернул код 1 из-за 51 информационного сообщения об устаревших импортах Material и Cupertino. Ошибок и предупреждений нет. На устройствах сценарии после разделения повторно не проходили.

## Обновление после первичного ревью

- Индекс Git больше не содержит upload-keystore.jks. Удаление из индекса подготовлено к коммиту, локальный файл на месте. История не менялась. Вопрос о ротации остаётся у владельца.
- В assets/svg/icons перенесены все 36 оригиналов владельца из assets/design/icons. Удалены каталоги assets/images, assets/icons и assets/svgs. В assets/branding сохранены исходники splash, launcher, Apple и Google. Обновлены pubspec.yaml, AppLogos, ElevatedContainer, HomePage, OnBoardingPage, CDLTestsView и PolicyPage. Нативные иконки платформ и учебные данные знаков сохранены.
- LocalizationWrapper формирует список из AppLanguage. Испанский включён вместо fr. В uk.json добавлен ключ question с исходной подстановкой.
- PurchaseBloc применяет одну проверку ID продукта, статуса, источника и наличия данных магазина при покупке и восстановлении. Поля квитанции сами по себе не подтверждают активную подписку. Для проверки истечения и отзыва требуется интеграция с доверенным сервером. См. [Google Play](https://developer.android.com/google/play/billing/security) и [StoreKit](https://developer.apple.com/documentation/storekit/transaction/currententitlements).
- [Проверка Firestore и подготовка переноса прогресса](CATALOG_REVIEW.md). Изменены assets/DB/tests_es/tests_es.json, .gitignore и статус раздела 1А в AGENTS.md. Записи в Firebase не выполнялись.
- Добавлены тесты assets_test.dart, catalog_contract_test.dart, progress_preview_test.dart и дополнен purchase_lifecycle_test.dart. Итог — 25 тестов проекта и ещё 4 прогона на локальных рабочих копиях. Анализатор всё ещё возвращает код 1 из-за 52 информационных замечаний об устаревших импортах. APK и сборка iOS Simulator содержат по 36 новых SVG и ноль файлов из старых каталогов. На iPhone Simulator визуально проверены главная и навигационные иконки. После смены ресурсов Android проверен на уровне сборки и состава APK.

Далее приведены результаты исходного этапа до этих изменений.

## Исходное состояние

Flutter 3.50.3 stable, Dart 3.14.3, ограничение проекта ^3.7.0. По pubspec.lock используются flutter_bloc 9.1.1, get_it 9.2.1, auto_route 11.1.0, easy_localization 3.0.8, Talker Flutter и BLoC 5.1.20, firebase_core 4.15.0, firebase_auth 6.7.0, cloud_firestore 6.10.0, in_app_purchase 3.3.1, shared_preferences 2.5.5, flutter_secure_storage 11.2.0 и sqflite 2.4.4. Уже существовал разрешённый граф зависимостей. Проверки запускались с `--no-pub`.

- В README приведены отсутствующие main_dev.dart и main_prod.dart. Фактическая точка входа — lib/main.dart. В Android не обнаружены описанные flavors.
- GetIt создаёт BLoC, Firebase и SQLite. После onboarding AutoRoute открывает вкладки главной, профиля и настроек. Главная ведёт к тестам, осмотру и знакам. Выбор темы и языка сохраняется в SharedPreferences.
- Исходный анализ дал 73 замечания, включая 8 предупреждений. Каталоги test и integration_test отсутствовали. Нативный RunnerTests на iOS содержит пустой testExample.
- Android не принимал AGP 9.0.1. В iOS Podfile.lock фиксировал Firebase/Database 12.9.0 при требуемой версии 12.19.0.

## Каталог и совместимость

Android и iOS указывают на один проект cdl-pro-cb12c. SettingsBloc читает Cloud Firestore, CDLTestsView разбирает первый документ снимка. Точные ID рабочих документов и содержимое Firebase на этом этапе не подтверждены. В тех же коллекциях есть пути прогресса. Нельзя выгружать их целиком как каталог. Загрузчик UploadData создаёт новые документы со случайными ID, а префикс tests совпадает с tests_ru, tests_uk и tests_es. Для обратной публикации этот код непригоден.

Число записей в локальных картах questions после декодирования. Это не резервные копии Firebase.

| Язык и коллекция | General | Combination | Air Brakes | Tanker | Double & Triple | HazMat |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Требуется | 800 | 190 | 150 | 107 | 80 | 60 |
| en CDLTests | 800 | 180 | 150 | 107 | 80 | 60 |
| ru CDLTestsRu | 799 | 170 | 149 | 107 | 80 | 60 |
| uk CDLTestsUk | 800 | 180 | 150 | 107 | 80 | 60 |
| es CDLTestsEs | 790 | 180 | 150 | 107 | 80 | 60 |

Метаданные free_limit во всех четырёх файлах совпадают с квотами 50, 25, 25, 20, 20, 30. Совпадение ID и порядка первых 30 HazMat в рабочем источнике ещё нужно подтвердить. OverviewCategoryPage делит фактическое количество по freeLimit. При нулевой квоте вычисление числа блоков небезопасно. Для General Knowledge предусмотрено 16 диапазонов и отдельная платная карточка «Все вопросы» на позиции 17 в QuizSectionItems.

## Сделанные изменения

- Один Talker и производный TalkerBlocObserver устанавливаются до запуска Firebase. Удалены вывод UID, URL, содержимого исключений, заголовков Dio и отладочные print. Для BLoC в диагностике остаются имена типов. Вне debug консоль и история Talker отключены.
- ProfileBloc отменяет подписку, очищает пользователя при потере сессии и использует восстановление Firebase Auth. Устранена передача ID-токена в signInWithCustomToken в двух реализациях входа. [Восстановление сессии Firebase](https://firebase.google.com/docs/auth/flutter/start) и [назначение custom tokens](https://firebase.google.com/docs/auth/flutter/custom-auth).
- «Запомнить меня» использует защищённое хранилище. Старый saved_password удаляется из SharedPreferences при инициализации. Если защищённая запись недоступна, после перезапуска может потребоваться повторный ввод. Пароль исключён из ProfileState.
- Исправлены закрытие PurchaseBloc до инициализации и обработка поздних ошибок потока. Два одинаковых обработчика восстановления StoreKit сведены к одному с отменой подписки в finally. Продукты и правила проверки покупки сохранены.
- Удалены неиспользуемые импорты, лишняя проверка null, неиспользуемые форматтеры и код времени молитв. Убраны циклы импорта BLoC через собственные файлы экспорта. Код языка берётся из AppLanguageExt.
- Минимально обновлён AGP до 9.1.1. CocoaPods согласовал нативные версии Firebase, Flutter поднял три значения deployment target проекта с 13 до 15 при уже заданном в Podfile минимуме 15.5.

## Открытые риски по приоритету

1. Git отслеживает upload-keystore.jks. Исправление .gitignore не удаляет его из истории. Владелец должен подтвердить назначение ключа и круг доступа к истории, затем принять решение о замене по [руководству Android](https://developer.android.com/studio/publish/app-signing). Файл не открывался и не удалялся.
2. PurchaseBloc проверяет непустые локальные данные покупки, восстановление опирается на статус магазина. Серверная проверка срока и отзыва прав не подтверждена. Ограничение блоков выполняется в UI, а полные вопросы включены в assets. Нужен согласованный контракт доступа.
3. CDLTestsBloc использует hashCode первого и последнего текста в ID попытки и текст вопроса как ключ ответа. Правка перевода может отвязать прогресс. Нужна проверка миграции до публикации JSON. Язык попытки сбрасывается в en. Между асинхронными чтениями и записями могут измениться UID и попытка. Локальный кэш имеет приоритет над сервером. RoadSignBloc сохраняет ответы и индекс без UID, в том числе для гостя.
4. В викторине используется прошедшее время с периодическим таймером. Запуск дублируется, сброс запускает отсчёт снова. Порог в calculateResults — 90%, пропуски входят в ошибки. Сохранение запускает слушатель QuizPage, а BuildProgressIndicator читает настройки и считает ответы в build. Требуется проверить фон, повторные нажатия, завершение и изоляцию аккаунтов.
5. AuthService и ProfileBloc дублируют авторизацию. InitialPage инициирует навигацию из build. Сохраняются циклы между UI, маршрутизатором и CDLTestsBloc, два ScreenUtilInit, повторная обёртка локализации, семь StatefulWidget и строки ошибок без перевода. В SQLite нет явной сортировки при выборке диапазона.
6. LocalizationWrapper перечисляет fr вместо es. В uk.json отсутствует верхнеуровневый ключ question. Каталог assets/svg/icons/ отсутствует, есть assets/svgs/ и дизайн-доски. Визуальная часть не менялась. До этапа интерфейса нужны исходные отдельные SVG.
7. Нет прямых импортов в lib для translator, dropdown_button2, firebase_database и cupertino_icons. Перед удалением проверить платформенные зависимости. flutter_hooks предусмотрен требованиями. Миграция импортов Material и Cupertino требует отдельной проверки совместимости SDK. У Gradle есть предупреждения о будущих требованиях к AGP и Kotlin, у CocoaPods — о конфигурации Profile и переходе на Swift Package Manager.

## Проверки после изменений

- dart format применён к изменённым Dart-файлам. git diff --check прошёл.
- flutter analyze --no-pub завершился с кодом 1. Ошибок и предупреждений нет. Остались 49 информационных замечаний о material.dart и 3 о cupertino.dart. Подавления не добавлялись.
- flutter test --no-pub прошёл, 15 тестов. До исправлений воспроизведены три сбоя профиля, три сбоя покупок и сохранение ссылки на исходное событие Talker. Проверены также загрузка четырёх комплектов через модель, квота HazMat, подсчёт результата, отсутствие постоянной записи гостевого ответа в CDLTestsBloc, формат времени и настройки диагностики. Firebase, магазин и защищённое хранилище в тестах заменены тестовыми реализациями.
- flutter build apk --debug --no-pub прошёл. На временном Pixel 10 проверены холодный старт, главная, шесть категорий, HazMat, диапазоны 1–30 и 31–60, отдельная карточка всех вопросов, открытие бесплатной попытки, отображение таймера, ответ, изменение счётчика, диалог гостя и возврат в каталог. После выхода в FlutterSharedPreferences.xml отсутствовали ключи _userAnswers, _currentPage и _elapsedTime. Серверные записи не проверялись.
- flutter build ios --simulator --debug --no-pub прошёл. На симуляторе iPhone 17 Pro Max подтверждены установка, запуск и отображение первого экрана onboarding. Прохождение викторины на iOS не проверено.
- Не проверены реальные учётные записи, восстановление платных прав, удаление аккаунта, поведение хранилища при аппаратном отказе, офлайн-синхронизация, смена аккаунтов, подписанные релизные сборки и сценарии на физических устройствах. Проверка флагов Talker не заменяет проверку релизной сборки. На этом этапе не выполнялась публикация по разделу 1А.

## Изменённые файлы

- `./`  `.gitignore`
- `android/`  `settings.gradle.kts`
- `docs/`  `REVIEW.md`
- `ios/`  `Podfile.lock`
- `ios/Runner.xcodeproj/`  `project.pbxproj`
- `lib/`  `main.dart`
- `lib/core/injections/`  `d_injection.dart`
- `lib/core/utils/`  `app_launcher.dart`, `database_helper.dart`, `date_formatters.dart`, `diagnostics.dart`, `enums.dart`, `secure_storage_service.dart`, `version_service.dart`
- `lib/data/impl/`  `auth_sevice.dart`
- `lib/presentation/blocs/cdl_tests_bloc/`  `cdl_tests_bloc.dart`
- `lib/presentation/blocs/onboarding/`  `onboarding_cubit.dart`
- `lib/presentation/blocs/profile_bloc/`  `profile_bloc.dart`, `profile_state.dart`
- `lib/presentation/blocs/purchase/`  `purchase_bloc.dart`
- `lib/presentation/blocs/road_sign_bloc/`  `abstract_road_sign_event.dart`, `road_sign_bloc.dart`
- `lib/presentation/blocs/settings_bloc/`  `settings_bloc.dart`, `settings_event.dart`, `settings_state.dart`
- `lib/presentation/pages/home/quiz/`  `main_category_page.dart`
- `lib/presentation/pages/home/quiz/views/`  `road_sign_view.dart`
- `lib/presentation/pages/profile/widgets/`  `profile_view.dart`
- `lib/presentation/pages/settings/`  `settings_page.dart`
- `lib/presentation/pages/settings/widgets/`  `lang_change_button.dart`
- `test/`  `purchase_lifecycle_test.dart`, `review_test.dart`
