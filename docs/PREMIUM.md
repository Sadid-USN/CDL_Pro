# Проверка Premium в CDL Pro

Проверка подготовлена локально. Функция не опубликована. Вход в CDL Pro не требуется. Восстановление использует текущий аккаунт App Store или Google Play. Между магазинами подписка не переносится.

## Подготовка Sandbox

1. Владелец подключает Blaze для cdl-pro-cb12c. Проверить права на развёртывание функций и доступность [Cloud Functions](https://firebase.google.com/docs/functions/get-started).
2. В [App Store Connect](https://developer.apple.com/documentation/appstoreserverapi/creating-api-keys-to-authorize-api-requests) подготовить ключ In-App Purchase для com.darulasar.cdlProApp. В корне проекта выполнить `firebase functions:secrets:set APPLE_IAP_PRIVATE_KEY --data-file /path/outside/project/key.p8 --project cdl-pro-cb12c`. Файл .p8 держать вне проекта. Публичные корневые сертификаты G2 и G3 в functions получены с [сайта Apple](https://www.apple.com/certificateauthority/).
3. Включить [Google Play Android Developer API](https://developers.google.com/android-publisher/getting_started). В Play Console выдать сервисному аккаунту выполнения функции доступ для чтения статуса подписок com.darulasar.cdl_pro. Используется Application Default Credentials. JSON-ключ в проекте не нужен.
4. В functions/.env.cdl-pro-cb12c указать PREMIUM_ENV=sandbox, APPLE_KEY_ID, APPLE_ISSUER_ID и числовой APPLE_APP_ID, каждый параметр на отдельной строке. Не включать секреты в .env или Flutter. Сверить пять идентификаторов из functions/subscriptions.js с обоими магазинами и проверить доступность тарифов.
5. Из functions выполнить `npm ci` и `npm test` под Node 22. Для локального теста HTTP подставить фиктивные параметры sandbox в functions/.env.local и фиктивный APPLE_IAP_PRIVATE_KEY в functions/.secret.local. Из корня выполнить `firebase emulators:exec --only functions --project demo-cdl-premium "node functions/test/emulator.cjs --smoke"`. Удалить временные параметры перед развёртыванием.
6. Для тестового развёртывания из корня выполнить `firebase deploy --only functions:premium --project cdl-pro-cb12c`. Проверить GET https://us-central1-cdl-pro-cb12c.cloudfunctions.net/verifyPremium и значение environment. Этот запрос проверяет доступность функции и режим. Права на API магазинов подтверждаются отдельными тестами.
7. Отладочная конфигурация VS Code для физического iPhone использует sandbox. Для Android использовать `--dart-define=PREMIUM_ENV=sandbox`. Этот флаг выбирает ожидаемый режим проверки и сам по себе не переводит магазин в тестовый режим. До нажатия кнопки оплаты проверить тестовый аккаунт и тестовый способ оплаты.

## Проверка в обоих магазинах

Выполнить отдельно в [Apple Sandbox](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox) и [Google Play с лицензированным тестировщиком](https://developer.android.com/google/play/billing/test). Зафиксировать платформу, сборку, сценарий и результат без данных аккаунтов или квитанций.

- Гость покупает тестовую подписку. Проверить доступ к платному блоку, перезапуск, переустановку и восстановление через тот же магазин. Другой аккаунт без подписки должен получить сообщение об отсутствии подписки.
- Проверить отмену диалога, отложенную оплату, повтор события и сбой сети. Подтверждение магазину происходит после положительного ответа сервера. После восстановления сети повторить восстановление.
- Проверить продление, отключение автопродления до окончания оплаченного периода, истечение, льготный период, отзыв с возвратом средств и смену аккаунта магазина. При потере доступа в платной викторине проверить сохранность ответов и доступ к бесплатной части.
- Убедиться, что тестовые покупки не открывают доступ в production. До перехода в production отдельно решить сценарий App Review с тестовой квитанцией. В одной инсталляции функции активна только одна среда. Не переключать работающий production на sandbox для тестирования.

## Ограничения перед выпуском

В сборках без PREMIUM_ENV оформление и получение Premium заблокированы. После проверок для выпуска потребуются режим production на сервере и соответствующий параметр сборки. Выпускать текущую сборку до настройки нельзя, включая обновление для действующих подписчиков.

[Apple](https://developer.apple.com/documentation/appstoreserverapi/get-all-subscription-statuses) проверяется по подписанным данным StoreKit 2 и актуальному статусу цепочки. [Google](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.subscriptionsv2/get) проверяется по токену, приложению, тарифу и сроку. Сервер подтверждает доступ максимум на пять минут. Приложение перепроверяет его при возврате на экран приложения и до истечения этого срока. При отсутствии связи доступ заканчивается по таймеру. Уведомления магазинов не подключены.

Проверка подтверждает действительность предъявленной покупки. Отдельного доказательства личности владельца магазина нет. До публичного выпуска предусмотреть защиту от повторного использования чужих квитанций и злоупотребления публичным endpoint, включая App Check и ограничение частоты. Встроенные каталоги остаются на устройстве. Ограничение доступа к ним применяется в Flutter.
