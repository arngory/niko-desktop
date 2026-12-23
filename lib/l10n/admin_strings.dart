import 'dart:ui' show Locale;

// GENERATED once from the Android app's strings (app/src/main/res, ui/admin), then kept by hand with them: the admin
// panel says the same on both.

/// The words of a node's admin panel, in Russian and English, as the Android app has them.
class AdminStrings {
  const AdminStrings(this._ru);

  factory AdminStrings.of(Locale locale) => AdminStrings(locale.languageCode == 'ru');

  final bool _ru;
  String get adAccessOn => _ru ? 'Доступ включён' : 'Access enabled';
  String get adAdmin => _ru ? 'Админ' : 'Admin';
  String get adAttest => _ru ? 'Аттестация телефонов' : 'Phone attestation';
  String get adAttestAdd => _ru ? 'Добавить' : 'Add';
  String get adAttestBoot => _ru ? 'Ключи загрузки' : 'Boot keys';
  String get adAttestBootBad => _ru ? 'Нужны 64 шестнадцатеричных знака.' : '64 hexadecimal digits are needed.';
  String get adAttestBootHelp => _ru
      ? 'Для GrapheneOS и подобных систем: SHA-256 ключа проверенной загрузки для модели телефона, его публикуют авторы системы.'
      : 'For GrapheneOS and the like: the SHA-256 of the verified-boot key for the phone\'s model, as the system\'s authors publish it.';
  String get adAttestBootKey => _ru ? 'SHA-256 ключа, 64 знака' : 'SHA-256 of the key, 64 digits';
  String get adAttestConsider => _ru ? 'Учитывать' : 'Consider';
  String get adAttestConsiderShort => _ru ? 'учитывать' : 'consider';
  String get adAttestConsiderSub => _ru
      ? 'Потоки с тегами проходят только с подтверждённых телефонов и по правилам, остальные — как обычно'
      : 'Tagged streams pass only from proven phones and by the rules, the rest pass as usual';
  String get adAttestDeny => _ru ? 'Отказывать неподтверждённым' : 'Refuse unproven clients';
  String get adAttestDenyConfirm => _ru
      ? 'Отказывать неподтверждённым? Компьютеры и телефоны без доказательства сразу потеряют naive. Доверенных пользователей это не коснётся.'
      : 'Refuse unproven clients? Computers and phones without a proof lose naive at once. Trusted users are not affected.';
  String get adAttestDenySub => _ru ? 'В режиме «Учитывать»' : 'In “Consider”';
  String adAttestDevices(Object a) => _ru ? 'Подтверждённые устройства: $a' : 'Proven devices: $a';
  String get adAttestDevicesNone => _ru ? 'Подтверждённых устройств нет' : 'No proven devices';
  String get adAttestLastTag => _ru
      ? 'Это последний разрешённый тег, без него строгий режим не пропустит ничего. Сначала смените режим.'
      : 'This is the last allowed tag, and without it strict lets nothing through. Change the mode first.';
  String adAttestList(Object a) => _ru ? 'Список отозванных ключей Google: $a' : 'Google\'s list of revoked keys: $a';
  String get adAttestListNone => _ru
      ? 'Списка отозванных ключей Google у ноды ещё нет'
      : 'The node has no list of Google\'s revoked keys yet';
  String get adAttestLoosenConfirm => _ru
      ? 'Ослабить проверку? Сейчас нода отказывает неподтверждённым в naive, а после этого может их пропускать.'
      : 'Loosen the check? The node refuses naive to unproven clients now, and may let them through after this.';
  String get adAttestMode => _ru ? 'Режим' : 'Mode';
  String adAttestMonths(Object a) => _ru ? '$a мес.' : '$a mo.';
  String get adAttestNaiveOnly => _ru
      ? 'Режим действует только на naive. Остальные профили он не закрывает.'
      : 'The mode is about naive only. It does not close the other profiles.';
  String get adAttestOff => _ru ? 'Выключена' : 'Off';
  String get adAttestOffSub => _ru ? 'Нода не просит доказательств' : 'The node asks for no proof';
  String get adAttestPatch => _ru ? 'Давность обновлений Android' : 'Age of Android updates';
  String get adAttestPatchHelp => _ru
      ? 'Телефон, чьи обновления безопасности старше, не подтвердится, а подтверждённый раньше перестанет считаться таким.'
      : 'A phone with older security updates cannot be proven, and one proven before no longer counts as such.';
  String adAttestPatchHint(Object a, Object b) => _ru ? 'Месяцев, от $a до $b' : 'Months, $a to $b';
  String adAttestRefused(Object a) => _ru ? 'Нода отказала: $a' : 'The node refused: $a';
  String get adAttestRemove => _ru ? 'Убрать' : 'Remove';
  String adAttestRemoveBoot(Object a) => _ru
      ? 'Убрать ключ загрузки $a? Телефоны с такой системой сразу перестанут считаться подтверждёнными.'
      : 'Remove the boot key $a? Phones with that system no longer count as proven, at once.';
  String adAttestRemoveTag(Object a) => _ru
      ? 'Убрать тег $a из разрешённых? В строгом режиме его потоки перестанут проходить.'
      : 'Take $a off the allowed tags? In strict its streams stop passing.';
  String adAttestRemoveTrusted(Object a) => _ru
      ? 'Больше не доверять $a без аттестации? Если нода отказывает неподтверждённым, устройства этого пользователя без доказательства сразу потеряют naive.'
      : 'Stop trusting $a without a proof? If the node refuses unproven clients, this user\'s devices without a proof lose naive at once.';
  String get adAttestRkp => _ru ? 'Только цепочки RKP' : 'RKP chains only';
  String get adAttestRkpSub => _ru ? 'Ключ, выданный Google удалённо' : 'A key Google provisioned remotely';
  String get adAttestStrict => _ru ? 'Строго' : 'Strict';
  String get adAttestStrictConfirm => _ru
      ? 'Включить строгий режим? Нода сразу начнёт отказывать в naive компьютерам, неподтверждённым телефонам и потокам без разрешённого тега. Для доверенных пользователей потоки без тега пройдут и дальше.'
      : 'Turn strict on? The node will at once refuse naive to computers, to unproven phones and to streams without an allowed tag. Untagged streams of trusted users still pass.';
  String get adAttestStrictNoTags => _ru
      ? 'Строгий режим пропускает только потоки с разрешёнными тегами, а их пока нет. Сначала добавьте хотя бы один.'
      : 'Strict lets through only streams with an allowed tag, and there is none yet. Add at least one first.';
  String get adAttestStrictShort => _ru ? 'строго' : 'strict';
  String get adAttestStrictSub => _ru
      ? 'Проходят только подтверждённые телефоны и только потоки с разрешёнными тегами'
      : 'Only proven phones pass, and only streams with an allowed tag';
  String get adAttestSwitchesHelp => _ru
      ? 'Отказ касается naive: компьютеры и телефоны без доказательства через него не пройдут. Цепочка RKP — ключ, который Google выдал телефону удалённо. Старые телефоны так не умеют и перестанут считаться подтверждёнными, даже если подтвердились раньше.'
      : 'The refusal is about naive: computers and phones without a proof do not pass through it. An RKP chain is a key Google provisioned to the phone remotely. Older phones cannot do this and no longer count as proven, even if they were before.';
  String get adAttestTag => _ru ? 'Тег' : 'Tag';
  String get adAttestTagBad => _ru
      ? 'Тег — это строчные латинские буквы, цифры и дефисы, внутри могут быть точки. Свой набор ноды — own:имя.'
      : 'A tag is small Latin letters, digits and hyphens, with dots inside. A set of the node\'s own is own:name.';
  String get adAttestTags => _ru ? 'Разрешённые теги' : 'Allowed tags';
  String get adAttestTagsHelp => _ru
      ? 'Имя набора правил, например ru-inside-only, или own:имя для своего набора ноды. В строгом режиме проходят только потоки с этими тегами.'
      : 'The name of a rule set, for example ru-inside-only, or own:name for a set of the node\'s own. In strict only streams with these tags pass.';
  String get adAttestTightenConfirm => _ru
      ? 'Продолжить? Нода проверит и подтверждённые раньше телефоны: те, что под новое условие не подходят, сразу перестанут считаться подтверждёнными, и нода откажет им в том же, в чём отказывает неподтверждённым.'
      : 'Go on? The node checks the phones proven before as well: those that do not meet the new condition no longer count as proven at once, and the node refuses what it refuses the unproven.';
  String adAttestTrustConfirm(Object a) => _ru
      ? 'Доверять $a без аттестации? Через naive пройдёт любой клиент с учётными данными этого пользователя, и подменённый тоже. Добавляйте только тех, кому верите как себе.'
      : 'Trust $a without a proof? Any client with this user\'s credentials passes through naive, a tampered one too. Add only those you trust as yourself.';
  String get adAttestTrusted => _ru ? 'Доверенные без аттестации' : 'Trusted without a proof';
  String get adAttestTrustedAll => _ru
      ? 'Все пользователи ноды уже в списке'
      : 'All of the node\'s users are on the list';
  String get adAudit => _ru ? 'Аудит' : 'Audit';
  String get adCancel => _ru ? 'Отмена' : 'Cancel';
  String get adDevice => _ru ? 'Устройство' : 'Device';
  String get adDevices => _ru ? 'Устройства' : 'Devices';
  String get adExpiry => _ru ? 'Срок доступа' : 'Access until';
  String get adExpiryDate => _ru ? 'До даты…' : 'Until a date…';
  String get adExpiryDateBad => _ru
      ? 'Это не дата: нужно 31.01.2027 или 2027-01-31.'
      : 'Not a date: use 2027-01-31 or 31.01.2027.';
  String get adExpiryDateHelp => _ru
      ? 'Доступ действует до конца этого дня.'
      : 'Access lasts until the end of that day.';
  String get adExpiryDateHint => _ru ? 'Дата, например 31.01.2027' : 'Date, for example 2027-01-31';
  String get adExpiryDatePast => _ru
      ? 'Этот день уже прошёл. Чтобы закрыть доступ сейчас, выключите его.'
      : 'That day has passed. To close access now, switch it off.';
  String adExpiryDays(Object a, Object b) => _ru ? '$a дней: до $b' : '$a days: until $b';
  String get adExpiryNever => _ru ? 'Бессрочно' : 'No expiry';
  String get adInvite => _ru ? 'Приглашение' : 'Invite';
  String get adKeys => _ru ? 'Ключи' : 'Keys';
  String get adLoading => _ru ? 'Загрузка…' : 'Loading…';
  String get adMembers => _ru ? 'Участники' : 'Members';
  String get adNode => _ru ? 'Узел' : 'Node';
  String get adNodeName => _ru ? 'Имя узла' : 'Node name';
  String get adNodeOld => _ru
      ? 'Нода этого ещё не умеет: обновите на ней raycontrol.'
      : 'The node cannot do this yet: update raycontrol on it.';
  String get adNote => _ru ? 'Заметка' : 'Note';
  String get adOff => _ru ? 'выкл.' : 'off';
  String get adOk => _ru ? 'ОК' : 'OK';
  String get adOn => _ru ? 'вкл.' : 'on';
  String get adPin => _ru ? 'PIN' : 'PIN';
  String get adPinSub => _ru ? '6 цифр, сообщается отдельно' : '6 digits, told separately';
  String get adPortsMetrics => _ru ? 'Порты и метрики' : 'Ports and metrics';
  String get adRefresh => _ru ? 'Обновить' : 'Refresh';
  String get adRelays => _ru ? 'Ретрансляторы' : 'Relays';
  String get adReleases => _ru ? 'Выпуски приложения' : 'App releases';
  String get adRevoke => _ru ? 'Отозвать' : 'Revoke';
  String get adRole => _ru ? 'Роль' : 'Role';
  String get adRoleUser => _ru ? 'Пользователь' : 'User';
  String get adSave => _ru ? 'Сохранить' : 'Save';
  String get adServiceOn => _ru ? 'Включена' : 'Enabled';
  String get adServices => _ru ? 'Службы' : 'Services';
  String get adSsh => _ru ? 'Аварийный SSH' : 'Emergency SSH';
  String get adTraffic => _ru ? 'Трафик' : 'Traffic';
  String adTrafficCuts(Object a, Object b) => _ru
      ? 'Израсходовано уже $b: с таким лимитом $a сразу потеряет доступ, до сброса счёта. Продолжить?'
      : '$a has used $b already: with this limit access closes at once, until the count is reset. Go on?';
  String adTrafficDay(Object a) => _ru ? 'День сброса: $a' : 'Reset day: $a';
  String get adTrafficDayHelp => _ru
      ? 'Счёт начинается с нуля в этот день в 00:00 UTC.'
      : 'The count starts from zero on this day at 00:00 UTC.';
  String adTrafficDayHint(Object a) => _ru ? 'День месяца, от 1 до $a' : 'Day of the month, 1 to $a';
  String get adTrafficExhausted => _ru ? 'лимит исчерпан' : 'limit used up';
  String get adTrafficLimit => _ru ? 'Лимит' : 'Limit';
  String get adTrafficLimitBad => _ru
      ? 'Нужно число гигабайт, например 50 или 0,5.'
      : 'A number of gigabytes, for example 50 or 0.5.';
  String get adTrafficMonthly => _ru
      ? 'Каждый месяц счёт начинается с нуля'
      : 'The count starts from zero every month';
  String get adTrafficNoReset => _ru ? 'без сброса' : 'never reset';
  String get adTrafficNone => _ru ? 'Счёт не сбрасывается' : 'The count is never reset';
  String get adTrafficPeriod => _ru ? 'Период' : 'Period';
  String adTrafficReset(Object a) => _ru ? 'счёт с нуля $a' : 'counted anew from $a';
  String get adTrafficRestart => _ru
      ? 'С этого лимита нода начнёт или перестанет считать трафик. Для этого она перезапустит Xray, и соединения всех пользователей через него оборвутся. Продолжить?'
      : 'With this limit the node starts or stops counting traffic. It restarts Xray for that, and the connections of all users through it drop. Go on?';
  String adTrafficUsed(Object a, Object b) => _ru ? '$a из $b' : '$a of $b';
  String get adTrafficZero => _ru ? 'Обнулить счёт' : 'Zero the count';
  String adTrafficZeroConfirm(Object a, Object b) => _ru
      ? 'Обнулить счёт трафика пользователя $a (сейчас $b)?'
      : 'Zero the traffic count of $a (now $b)?';
  String get adTtl => _ru ? 'Срок' : 'Valid for';
  String get adUpdate => _ru ? 'Обновить' : 'Update';
  String adUserExpired(Object a) => _ru ? 'срок истёк $a' : 'expired $a';
  String get adVersion => _ru ? 'Версия' : 'Version';
  String get copySuccess => _ru ? 'Скопировано' : 'Copied';
  String nodeAttestProven(Object a, Object b) => _ru ? 'подтверждён · $a · до $b' : 'proven · $a · until $b';
  String get access => _ru ? 'Аварийный доступ по SSH' : 'Emergency SSH access';
  String get accessHelp => _ru
      ? 'Адреса (CIDR), с которых SSH доступен без SPA. Держите список коротким.'
      : 'Addresses (CIDR) that reach SSH without SPA. Keep this list short.';
  String get accessHint => _ru ? '203.0.113.0/24, по одному на строку' : '203.0.113.0/24, one per line';
  String get active => _ru ? 'активен' : 'active';
  String get apply => _ru ? 'Применить' : 'Apply';
  String get applyBusy => _ru
      ? 'Нода занята другим применением или обновлением: попробуйте позже.'
      : 'The node is busy with another apply or an update: try again later.';
  String get applyDone => _ru ? 'Применено на ноде.' : 'Applied on the node.';
  String applyFailed(Object a) => _ru ? 'Не применено: $a' : 'Not applied: $a';
  String get applyHuman => _ru ? 'Исправить это может только root на ноде.' : 'Only root on the node can see to it.';
  String get applyLost => _ru
      ? 'Итог этого применения не получен: статус применения на ноде с тех пор сменился. Итог каждого запуска есть в журнале на ноде: journalctl -u raycontrol-apply.service.'
      : 'This apply\'s outcome was not read: the node\'s apply status has moved on since. journalctl -u raycontrol-apply.service on the node has every run.';
  String get applyNoOutcome => _ru
      ? 'Итога применения нет 10 минут: его покажет rayctl apply status на ноде.'
      : 'No outcome of the apply in 10 minutes: rayctl apply status on the node tells it.';
  String get applyNow => _ru
      ? 'Применить сейчас? Нода выполнит rayctl apply, как разрешил её root.'
      : 'Apply now? The node runs rayctl apply, as its root allows.';
  String get applyOld => _ru
      ? 'Эта нода не применяет по запросу (до raycontrol v0.37.2): выполните rayctl apply на ноде.'
      : 'This node does not apply by request (before raycontrol v0.37.2): run rayctl apply on the node.';
  String applyRefused(Object a) => _ru ? 'Нода не применила: $a' : 'The node did not apply: $a';
  String get applyRequested => _ru ? 'Нода приняла запрос на применение' : 'The node took the request to apply';
  String get applyRunning => _ru ? 'Применяется на ноде…' : 'Applying on the node…';
  String get applyStillWaits => _ru
      ? 'Фронт ещё не подхватил все сервисы: подхватит в течение минуты.'
      : 'The front has not taken every service yet: it does within a minute.';
  String get applyUnreachable => _ru
      ? 'Применение: нода не отвечает (rayd перезапускается при apply), спрашиваем снова…'
      : 'Applying: the node does not answer (rayd restarts in an apply), asking again…';
  String get applyUntouched => _ru ? 'На ноде ничего не изменилось.' : 'Nothing changed on the node.';
  String get applyWaiting => _ru
      ? 'Применение: ждём, пока юнит root на ноде возьмёт запрос…'
      : 'Applying: waiting for root\'s unit on the node to take the request…';
  String get awaitsApply => _ru ? 'Ждёт применения' : 'Waits for apply';
  String get awaitsApplyHint => _ru
      ? 'Ждёт применения на ноде: выполните там rayctl apply от root. До этого у сервиса нет процесса и строки в подписках.'
      : 'Waits to be applied on the node: run rayctl apply there as root. Until then the service has no process and no line in subscriptions.';
  String get awaitsApplyRemote => _ru
      ? 'Ждёт применения на ноде. root там разрешил применять отсюда: «Применить» запустит rayctl apply на ноде.'
      : 'Waits to be applied on the node. Root there allows it from here: Apply runs rayctl apply on the node.';
  String deleteService(Object a) => _ru
      ? 'Удалить сервис $a? Его клиенты потеряют к нему доступ.'
      : 'Delete service $a? Its clients lose it.';
  String deleteUser(Object a) => _ru
      ? 'Удалить пользователя $a со всеми устройствами?'
      : 'Delete user $a with all their devices?';
  String get denied => _ru
      ? 'Нода не разрешает это устройству: нужно устройство администратора, зарегистрированное по приглашению.'
      : 'The node does not allow this to this device: it needs an admin device registered through an invite.';
  String get disabled => _ru ? 'отключён' : 'disabled';
  String get dns => _ru ? 'DNS-провайдер' : 'DNS provider';
  String get dnsCheck => _ru ? 'Проверить зоны туннелей' : 'Check the tunnels\' zones';
  String dnsCheckLast(Object a, Object b) => _ru ? 'Последняя проверка $a: $b' : 'Last check $a: $b';
  String get dnsCheckLimited => _ru
      ? 'Повтор в пределах 30 с: это предыдущая проверка'
      : 'Asked again within 30 s: this is the previous check';
  String get dnsCheckSummary => _ru
      ? 'Делегирование, фронт и бэкенд ноды, публичные резолверы'
      : 'The delegation, the node\'s front and backend, public resolvers';
  String dnsChecked(Object a) => _ru ? 'Проверено $a' : 'Checked $a';
  String get dnsInSync => _ru ? 'Менять нечего: зона в порядке' : 'Nothing to change: the zone is in sync';
  String get dnsNone => _ru ? 'нет: записи заводятся вручную' : 'none: the records are made by hand';
  String dnsRecords(Object a) => _ru ? 'записей, нужных ноде: $a' : 'records the node needs: $a';
  String get dnsRemove => _ru ? 'Убрать провайдера' : 'Remove the provider';
  String get dnsRemoveConfirm => _ru
      ? 'Убрать DNS-провайдера и записи ноды из зоны? Вместе с ними уйдут делегирование зон туннелей и имена ноды: туннели и сертификат перестанут резолвиться, пока записи не заведут снова.'
      : 'Remove the DNS provider and the node\'s records from the zone? The tunnels\' delegation and the node\'s names go with them: the tunnels and the certificate stop resolving until the records are made again.';
  String get dnsSync => _ru ? 'Синхронизировать записи' : 'Sync the records';
  String get dnsToken => _ru ? 'API-токен провайдера' : 'Provider API token';
  String get dnsTokenHelp => _ru
      ? 'Токен Cloudflare с правами Zone.DNS:Edit и Zone.Zone:Read на зону ноды. Нода хранит его и больше не показывает.'
      : 'A Cloudflare token with Zone.DNS:Edit and Zone.Zone:Read on the node\'s zone. The node keeps it and never shows it again.';
  String get dnsTokenHint => _ru ? 'API-токен Cloudflare' : 'Cloudflare API token';
  String get empty => _ru ? 'Пока пусто' : 'Nothing here yet';
  String expires(Object a) => _ru ? 'до $a' : 'until $a';
  String get invite => _ru ? 'Пригласить устройство' : 'Invite a device';
  String get inviteCreate => _ru ? 'Создать приглашение' : 'Create the invite';
  String inviteCreated(Object a, Object b, Object c) => _ru
      ? 'Одноразовое приглашение для $a/$b, действует до $c. Отсканируйте его в Niko на новом устройстве или передайте по доверенному каналу: устройство получит тот, кто воспользуется им первым.'
      : 'One-time invite for $a/$b, valid until $c. Scan it in Niko on the new device, or send it over a trusted channel: whoever uses it first gets the device.';
  String inviteHelp(Object a) => _ru
      ? 'Одно приглашение — одно устройство пользователя $a: в Niko на нём «Добавить профиль» → «Отсканировать QR-код» или откройте приглашение как ссылку. Устройство зарегистрируется само и будет обновлять подписку пользователя.'
      : 'One invite, one device of $a: in Niko on that device, Add Profile → Scan QR code, or open the invite as a link. The device registers itself and keeps the user\'s subscription up to date.';
  String inviteHelpCreated(Object a) => _ru
      ? 'Пользователь $a создан. К ноде он подключается через свои устройства: пригласите первое сейчас или позже на странице пользователя. Одно приглашение — одно устройство: в Niko на нём «Добавить профиль» → «Отсканировать QR-код» или откройте приглашение как ссылку.'
      : '$a is created. A user reaches the node through their devices: invite the first one now, or later on the user\'s page. One invite, one device: in Niko on it, Add Profile → Scan QR code, or open the invite as a link.';
  String invitePending(Object a) => _ru ? 'приглашение, действует до $a' : 'invite, valid until $a';
  String invitePinIs(Object a) => _ru
      ? 'PIN: $a. Сообщите его не тем каналом, что приглашение (звонком, лично); больше он не покажется.'
      : 'PIN: $a. Tell it by another channel than the invite (a call, in person); it is not shown again.';
  String get inviteTtl => _ru ? 'Приглашение действует' : 'The invite is valid for';
  String inviteWithdraw(Object a, Object b) => _ru
      ? 'Отозвать приглашение для $a/$b? По нему больше нельзя будет зарегистрировать устройство.'
      : 'Withdraw the invite for $a/$b? It can no longer register a device.';
  String lastSshDelete(Object a) => _ru
      ? '$a — последний включённый SSH-сервис ноды. Без него со следующим снимком SSH закроется для всех, включая адреса админов (уже открытые сессии продолжатся). Всё равно удалить?'
      : '$a is the node\'s last enabled SSH service. Without it SSH is closed to everyone, the admin addresses included, at the next snapshot (sessions open now go on). Delete it anyway?';
  String lastSshDisable(Object a) => _ru
      ? '$a — последний включённый SSH-сервис ноды. Без него со следующим снимком SSH закроется для всех, включая адреса админов (уже открытые сессии продолжатся). Всё равно отключить?'
      : '$a is the node\'s last enabled SSH service. Without it SSH is closed to everyone, the admin addresses included, at the next snapshot (sessions open now go on). Disable it anyway?';
  String limit(Object a) => _ru ? 'лимит $a' : 'limit $a';
  String get lost => _ru
      ? 'Нода получила запрос, но ответ потерян: действие могло выполниться. Обновите список, прежде чем повторять.'
      : 'The node got the request but its answer was lost: it may have taken effect. Refresh before trying again.';
  String get metrics => _ru ? 'Метрики' : 'Metrics';
  String get metricsSummary => _ru
      ? 'Сводные счётчики ноды, без имён'
      : 'Aggregate counters of the node, without names';
  String get mirror => _ru ? 'Релизы приложения на ноде' : 'App releases on the node';
  String mirrorChecked(Object a) => _ru ? 'Проверка GitHub: $a' : 'GitHub checked: $a';
  String get mirrorEmpty => _ru ? 'пока нет' : 'none yet';
  String mirrorError(Object a) => _ru ? 'Последняя проверка не удалась: $a' : 'The last check failed: $a';
  String get mirrorOff => _ru
      ? 'Выключено: устройства обновляются только с GitHub'
      : 'Off: devices update from GitHub only';
  String mirrorOn(Object a) => _ru ? 'Включено: $a' : 'On: $a';
  String get mirrorTurnOff => _ru
      ? 'Перестать держать релизы приложения на ноде? Устройства, которым GitHub недоступен, останутся без обновлений.'
      : 'Stop keeping the app\'s releases on the node? Devices that cannot reach GitHub lose their source of updates.';
  String get mirrorTurnOn => _ru
      ? 'Держать релизы приложения на ноде? Нода скачивает их с GitHub, проверяет подпись и раздаёт своим устройствам, которым GitHub недоступен. Приложение проверяет подпись ещё раз.'
      : 'Keep the app\'s releases on the node? It downloads them from GitHub, checks their signature and gives them to its devices that cannot reach GitHub. The app checks the signature again.';
  String get network => _ru ? 'Сеть' : 'Network';
  String get noExpiry => _ru ? 'бессрочно' : 'no expiry';
  String get noLimit => _ru ? 'без лимита трафика' : 'no traffic limit';
  String get noServices => _ru ? 'нет сервисов' : 'no services';
  String get nodeNameHelp => _ru
      ? 'Клиенты показывают его вместо адреса ноды после следующего обновления подписки. Не больше 48 символов; пустое убирает имя.'
      : 'Clients show it in place of the node\'s address after their next subscription update. At most 48 characters; empty removes it.';
  String get nodeNameNone => _ru ? 'нет (клиенты показывают адрес)' : 'none (clients show its address)';
  String nodeNameSet(Object a) => _ru ? 'Имя ноды: $a' : 'Node name: $a';
  String get nodeNoteHelp => _ru
      ? 'Клиенты показывают его у ноды простым текстом после следующего обновления подписки: лимиты, правила. Одна строка до 200 символов (эмодзи может занять несколько); пустое убирает описание.'
      : 'Clients show it with the node as plain text after their next subscription update: limits, rules. One line of at most 200 characters (an emoji may take several); empty removes it.';
  String get nodeNoteNone => _ru ? 'нет' : 'none';
  String nodeNoteSet(Object a) => _ru ? 'Описание: $a' : 'Note: $a';
  String nodeNoteTooLong(Object a, Object b) => _ru
      ? 'Символов: $a, нода берёт не больше $b'
      : '$a characters: the node takes at most $b';
  String get optionAnswer => _ru ? 'Ответ чужим' : 'Answer to strangers';
  String get optionAuth => _ru ? 'Подпись запросов (dnsauth)' : 'Query authentication (dnsauth)';
  String get optionAuthHint => _ru ? 'Подсказка ключа (dnsauth-v2)' : 'Key hint (dnsauth-v2)';
  String optionConfirm(Object a, Object b, Object c, Object d) => _ru
      ? '$a у $b: $c → $d? Применится сразу: клиенты, которые не умеют новое значение, потеряют сервис.'
      : '$a of $b: $c → $d? It applies at once: clients that cannot use the new value lose the service.';
  String get optionDeviceConnections => _ru
      ? 'Соединений на устройство (0: по умолчанию)'
      : 'Connections per device (0: the default)';
  String get optionDownMbps => _ru ? 'От клиентов, Мбит/с (0: без потолка)' : 'From clients, Mbit/s (0: no ceiling)';
  String get optionMaxConnections => _ru
      ? 'Соединений всего (0: по умолчанию)'
      : 'Connections in all (0: the default)';
  String get optionOpen => _ru ? 'TCP 443 открыт для всех' : 'TCP 443 open to everyone';
  String get optionPeers => _ru
      ? 'Публичные пиры (tls://хост:порт, …; none: нет)'
      : 'Public peers (tls://host:port, …; none: off)';
  String get optionRotateSni => _ru ? 'Менять имя сервера' : 'Rotate the server name';
  String get optionSeal => _ru ? 'Запечатывание ответов' : 'Answer seal';
  String optionSet(Object a, Object b) => _ru ? '$a = $b' : '$a = $b';
  String get optionSpareZones => _ru ? 'Запасные зоны' : 'Spare zones';
  String get optionTarget => _ru ? 'Цель (ХОСТ:ПОРТ)' : 'Target (HOST:PORT)';
  String get optionTargetBad => _ru
      ? 'ХОСТ:ПОРТ: имя или адрес (IPv6 — в квадратных скобках) и порт от 1 до 65535'
      : 'HOST:PORT: a name or an address (an IPv6 one in brackets) and a port from 1 to 65535';
  String optionTargetConfirm(Object a, Object b, Object c) => _ru
      ? 'Цель сервиса $a: $b → $c? Применится сразу; ссылки клиентов останутся прежними.'
      : 'The target of $a: $b → $c? It applies at once; the clients\' links stay as they are.';
  String get optionTargetHelp => _ru
      ? 'Сайт, который отвечает всем, кто не клиент (сканеру, браузеру). Ключи, shortId и имя сервера остаются, поэтому ссылки клиентов не меняются. Локальный адрес или 127.0.0.1:ПОРТ подходят; собственный адрес ноды (кроме loopback), 0.0.0.0 и :: не принимаются. Нода проверяет цель, прежде чем её принять.'
      : 'The site that answers whoever is not a client (a probe, a browser). The keys, shortIds and server name stay, so the clients\' links do not change. A local address or 127.0.0.1:PORT works; the node\'s own non-loopback address, 0.0.0.0 and :: are refused. The node checks the target before it takes it.';
  String get optionTargetOld => _ru
      ? 'Нода на версии до v0.27.0: она не умеет менять цель REALITY.'
      : 'The node is older than v0.27.0: it cannot change a REALITY target.';
  String get optionUpMbps => _ru ? 'К клиентам, Мбит/с (0: без потолка)' : 'To clients, Mbit/s (0: no ceiling)';
  String get optionZone => _ru ? 'Главная зона (из запасных)' : 'Main zone (from the spare ones)';
  String get options => _ru ? 'Настройки' : 'Settings';
  String get portAcme => _ru
      ? 'все, пока выпускается сертификат (HTTP-01)'
      : 'everyone while a certificate is issued (HTTP-01)';
  String get portAdmin => _ru
      ? 'адреса админов, а после стука — устройства с доступом к SSH'
      : 'the admin addresses, and devices allowed SSH after the knock';
  String get portChosen => _ru ? 'задан при установке' : 'chosen at install';
  String portCurrent(Object a, Object b) => _ru ? 'сейчас $a, до $b' : 'now $a, until $b';
  String get portEveryone => _ru ? 'все' : 'everyone';
  String get portFixed => _ru ? 'постоянный' : 'fixed';
  String get portRandom => _ru ? 'выбран нодой' : 'drawn by the node';
  String get portSpa => _ru ? 'после стука' : 'after the knock';
  String get portSshd => _ru ? 'порт sshd при установке' : 'sshd\'s port at install';
  String get ports => _ru ? 'Порты' : 'Ports';
  String get portsHelp => _ru
      ? 'Что должен пропускать файрвол перед нодой. Диапазон ротации пропускается целиком: его порт меняется со временем.'
      : 'What a firewall in front of the node must let in. A rotating range is let in whole: its port changes over time.';
  String get portsOld => _ru
      ? 'Нода на версии до v0.27.0: она не перечисляет свои порты.'
      : 'The node is older than v0.27.0: it does not list its ports.';
  String get portsSummary => _ru
      ? 'Все порты ноды — для файрвола провайдера'
      : 'Every port of the node, for a provider\'s firewall';
  String get registered => _ru ? 'зарегистрирован по приглашению' : 'registered by invite';
  String relay(Object a) => _ru ? 'Релей $a' : 'Relay $a';
  String get relayAccessHelp => _ru
      ? 'SSH хоста релея: порт и адреса, которым он открыт без SPA. Пустое поле оставляет как есть.'
      : 'The relay host\'s SSH: its port and the addresses that reach it without SPA. An empty field keeps what is set.';
  String get relayCurrent => _ru ? 'актуален' : 'up to date';
  String get relayDone => _ru ? 'обновлён' : 'updated';
  String get relayFailed => _ru ? 'не удалось' : 'failed';
  String get relayHintOff => _ru
      ? 'На relay от root: rayctl update remote on'
      : 'On the relay, as root: rayctl update remote on';
  String get relayHintUnknown => _ru
      ? 'Старше v0.28.0 или ни разу не подключался: на relay от root выполните rayctl update, затем rayctl update remote on'
      : 'Older than v0.28.0, or never connected: on the relay, as root, run rayctl update, then rayctl update remote on';
  String relayLastHeard(Object a) => _ru ? 'Последний раз на связи в $a' : 'Last heard from at $a';
  String get relayNeverHeard => _ru ? 'Нода о нём ни разу не слышала' : 'The node has never heard from it';
  String get relayNoVersion => _ru ? 'версия неизвестна' : 'version not known';
  String get relayOff => _ru
      ? 'отстаёт, root не разрешил обновление удалённо'
      : 'behind, its root does not allow remote updates';
  String get relayOffered => _ru ? 'предложено, ответа ещё нет' : 'offered, no answer yet';
  String get relayReasonBundle => _ru
      ? 'пакет relay пропал или не читается'
      : 'the relay\'s bundle is gone or unreadable';
  String get relayReasonBusy => _ru
      ? 'занят или отложил (другое обновление или недавний сбой)'
      : 'busy or put off (another update, or one failed recently)';
  String get relayReasonCheck => _ru
      ? 'проверка после установки не прошла; откат'
      : 'the check after the install failed; rolled back';
  String get relayReasonDownload => _ru
      ? 'ни GitHub, ни зеркала не отдали файлы'
      : 'neither GitHub nor the mirrors gave the files';
  String get relayReasonInstall => _ru ? 'установка не прошла; откат' : 'the install failed; rolled back';
  String get relayReasonInterrupted => _ru
      ? 'обновление оборвалось; откат, если что-то успело измениться'
      : 'the update was cut off; rolled back if it had changed anything';
  String get relayReasonNoWord => _ru ? 'relay замолчал' : 'the relay went silent';
  String get relayReasonNotTaken => _ru
      ? 'root на relay не взял запрос за час'
      : 'root on the relay did not take the request within an hour';
  String get relayReasonOpen => _ru
      ? 'прежний relay не вернулся: хост открыт и не пересылает, нужен root'
      : 'the previous relay did not come back: the host is open and does not forward, root is needed';
  String get relayReasonPlace => _ru
      ? 'первый бинарник не встал на место (диск)'
      : 'the first binary could not be put in place (disk)';
  String get relayReasonPolicy => _ru
      ? 'root на relay выключил удалённые обновления'
      : 'its root turned remote updates off';
  String get relayReasonSignature => _ru
      ? 'подпись не та или для другой версии'
      : 'the signature is wrong or for another version';
  String get relayReasonSsh => _ru
      ? 'периметр не пустил бы SSH на порт sshd relay'
      : 'the perimeter would not let SSH in on the relay\'s sshd port';
  String get relayReasonStale => _ru ? 'запрос старше часа' : 'the request was over an hour old';
  String get relayReasonUnfinished => _ru
      ? 'прошлое обновление руками не закончено: нужен root на relay'
      : 'an earlier update by hand is unfinished: root on the relay is needed';
  String get relayReasonVersion => _ru
      ? 'версия не взята (не новее, слишком старая или отложена там)'
      : 'the version was not taken (not newer, too old, or held back there)';
  String get relayRequested => _ru ? 'обновление запрошено' : 'asked to update';
  String get relayRolledBack => _ru ? 'откатился' : 'rolled back';
  String get relayRunning => _ru ? 'обновляется' : 'updating';
  String relaySince(Object a) => _ru ? 'с $a' : 'since $a';
  String get relaySshPort => _ru ? 'Порт SSH (пусто: не менять)' : 'SSH port (empty: keep it)';
  String get relayUnknown => _ru ? 'неизвестно' : 'not known';
  String get relayWaiting => _ru ? 'ждёт своей очереди' : 'waiting for its turn';
  String relaysCount(Object a) => _ru ? 'Relay: $a' : 'Relays: $a';
  String get relaysHelp => _ru
      ? 'Нода называет свою версию своим relay, и каждый relay, на котором root это разрешил (там rayctl update remote on), обновляется сам, по одному. Обновить или придержать relay с телефона нельзя: root на relay придерживает его командой rayctl update remote off.'
      : 'The node names its own version to its relays, and each relay whose root allows it (rayctl update remote on there) updates by itself, one at a time. A relay cannot be updated or held from the phone: root on the relay holds it with rayctl update remote off.';
  String get relaysRoot => _ru
      ? 'Добавлять и удалять релеи и выпускать их бандлы может только root на ноде (rayctl).'
      : 'Relays are added and removed, and their bundles issued, by root on the node (rayctl).';
  String get renew => _ru ? 'Новые учётные данные' : 'New credentials';
  String renewConfirm(Object a) => _ru
      ? 'Выдать пользователю $a новые учётные данные? Старые перестанут работать через несколько секунд, и все его устройства потеряют соединение, пока не получат подписку заново: Niko делает это при ближайшей проверке соединения, в течение примерно 10 минут (через 15–30 с после смены сети; спящий телефон — когда проснётся).'
      : 'Give $a new credentials? The old ones stop working within seconds, and every device of $a loses its connection until it fetches its subscription, which Niko does at its next connection check, within about 10 minutes (15–30 s after a network change; a sleeping phone once it wakes).';
  String get renewOld => _ru
      ? 'Нода на версии до v0.27.0: она не умеет менять учётные данные пользователя.'
      : 'The node is older than v0.27.0: it cannot renew a user\'s credentials.';
  String renewed(Object a, Object b) => _ru
      ? 'Новых учётных данных у пользователя $a: $b. Его устройства переподключатся, когда получат подписку заново, — в течение примерно 10 минут.'
      : 'New credentials of $a: $b. $a\'s devices reconnect once they fetch their subscription, within about 10 minutes.';
  String renewedNone(Object a) => _ru
      ? 'У пользователя $a ещё нет учётных данных: менять нечего.'
      : '$a has no credentials yet: nothing to renew.';
  String revoke(Object a, Object b) => _ru
      ? 'Отозвать $a/$b? Устройство сразу потеряет доступ, а пользователь $a получит новые учётные данные: остальные его устройства потеряют соединение, пока не получат подписку заново. Niko делает это при ближайшей проверке соединения, в течение примерно 10 минут. Нода на версии до v0.27.0 учётные данные не меняет.'
      : 'Revoke $a/$b? It loses access at once, and $a gets new credentials: $a\'s other devices lose their connection until they fetch their subscription, which Niko does at its next connection check, within about 10 minutes. A node older than v0.27.0 changes no credentials.';
  String get revoked => _ru ? 'отозван' : 'revoked';
  String revokedAlready(Object a, Object b) => _ru
      ? 'Устройство $a/$b уже было отозвано: ничего не изменилось.'
      : '$a/$b was revoked already: nothing changed.';
  String revokedInvite(Object a, Object b) => _ru
      ? 'Приглашение для $a/$b отозвано.'
      : 'The invite for $a/$b is withdrawn.';
  String revokedNoCredentials(Object a, Object b) => _ru
      ? 'Устройство $a/$b отозвано. У пользователя $a ещё нет учётных данных, менять было нечего.'
      : '$a/$b is revoked. $a has no credentials yet, so none changed.';
  String revokedRenewed(Object a, Object b, Object c) => _ru
      ? 'Устройство $a/$b отозвано. Новых учётных данных у пользователя $a: $c. Остальные его устройства отключены, пока не получат подписку заново: Niko делает это при ближайшей проверке соединения, в течение примерно 10 минут (через 15–30 с после смены сети; спящий телефон — когда проснётся).'
      : '$a/$b is revoked. New credentials of $a: $c. $a\'s other devices are cut until they fetch their subscription, which Niko does at its next connection check, within about 10 minutes (15–30 s after a network change; a sleeping phone once it wakes).';
  String get roleAdmin => _ru
      ? 'Админ: ещё и управляет нодой с этого устройства'
      : 'Admin: also manages the node from that device';
  String get roleUser => _ru ? 'Пользователь: подключается через ноду' : 'User: connects through the node';
  String get rotate => _ru ? 'Сменить ключи' : 'Change the keys';
  String rotateAt(Object a) => _ru ? 'Ключи сменятся $a' : 'The keys switch at $a';
  String get rotateKeyGone => _ru
      ? 'Новый ключ; старый больше не принимается'
      : 'A new key; the old one is no longer accepted';
  String get rotateKeyGrace => _ru
      ? 'Сейчас, старый ключ ещё принимается какое-то время: клиенты получат новый с подпиской'
      : 'Now, the old key still accepted for a while: clients take the new one with their subscription';
  String rotateKeyInGrace(Object a) => _ru
      ? 'Предыдущая ротация ещё в периоде grace: прежний ключ принимается до $a. Новая ротация сейчас сразу его отбросит, и клиенты, которые с тех пор не обновили подписку, потеряют туннель до обновления. Всё равно сменить ключ?'
      : 'The previous rotation is still in its grace: the key before it is accepted until $a. Rotating again now drops that key at once, and clients that have not fetched their subscription since lose the tunnel until they do. Rotate anyway?';
  String get rotateKeyNow => _ru
      ? 'Сейчас, старый ключ отвергается сразу (утёк): клиенты теряют туннель до обновления подписки'
      : 'Now, the old key refused at once (a leaked key): clients lose the tunnel until they update the subscription';
  String get rotateKeyNowConfirm => _ru
      ? 'Отвергнуть старый ключ сразу? Все клиенты сервиса потеряют его до обновления подписки.'
      : 'Refuse the old key at once? Every client of the service loses it until it updates its subscription.';
  String rotateKeyUntil(Object a) => _ru
      ? 'Новый ключ; старый принимается до $a'
      : 'A new key; the old one is accepted until $a';
  String get rotateNow => _ru
      ? 'Сейчас: утечка ключа или блокировка имени; клиенты перезапросят подписку'
      : 'Now: a leaked key or a blocked name; clients fetch the subscription again';
  String get rotatePlanned => _ru
      ? 'Через срок публикации: клиенты заранее получат новые ключи'
      : 'After the lead time: clients get the new keys first';
  String get rotateSeal => _ru ? 'Сменить ключ запечатывания' : 'Change the seal key';
  String get rotateService => _ru ? 'Сменить ключ сервиса' : 'Change the service key';
  String get serviceApply => _ru
      ? 'Сервис, которому нужен свой процесс или порт в файрволе хоста, заработает после rayctl apply на ноде.'
      : 'A service that needs its own process or a port in the host firewall starts after rayctl apply on the node.';
  String serviceAwaits(Object a) => _ru
      ? '$a ждёт применения на ноде: пока root не выполнит там rayctl apply, у сервиса нет процесса, маршрута на фронте и строки в подписках.'
      : '$a waits to be applied on the node: until root runs rayctl apply there, it has no process, the front has no route to it and subscriptions have no line of it.';
  String get serviceKind => _ru ? 'Вид сервиса' : 'Kind of the service';
  String get serviceName => _ru ? 'Имя' : 'Name';
  String serviceWarned(Object a) => _ru ? 'Нода о сервисе $a:' : 'The node about $a:';
  String get spaPorts => _ru ? 'Открытые сейчас порты SPA' : 'SPA ports open now';
  String get summary => _ru ? 'Сводки клиентов' : 'Client summaries';
  String get summaryNetworks => _ru ? 'Сети' : 'Networks';
  String get summaryOff => _ru ? 'Выключено: устройства не шлют отчёты' : 'Off: devices send no reports';
  String summaryOn(Object a, Object b, Object c) => _ru
      ? 'Сетей: $a, отчётов из мелких: $b, за $c дн.'
      : '$a networks, $b reports from smaller ones, for $c days';
  String get thisDevice => _ru ? 'Это устройство' : 'This device';
  String get unauthenticated => _ru
      ? 'Нода больше не знает это устройство: его отозвали, либо его пользователь отключён или истёк.'
      : 'The node no longer knows this device: it was revoked, or its user was disabled or expired.';
  String get update => _ru ? 'Обновление ноды' : 'Node update';
  String updateAuto(Object a, Object b) => _ru ? 'Патч-релизы сами, $a ($b)' : 'Patch releases on their own, $a ($b)';
  String updateAvailable(Object a, Object b) => _ru ? 'Версия $a; вышел релиз $b' : 'Version $a; release $b is out';
  String updateConfirm(Object a) => _ru
      ? 'Обновить ноду до $a? Перезапустятся rayd, его API и туннели: соединения через ноду пропадут на минуту-другую. Неудачное обновление откатывается к версии, что работает сейчас.'
      : 'Update the node to $a? rayd, its API and the tunnels restart: connections through the node drop for a minute or two. An update that fails rolls back to the version running now.';
  String updateCurrent(Object a) => _ru ? 'Версия $a' : 'Version $a';
  String updateDone(Object a, Object b, Object c) => _ru ? 'Обновлено $a → $b, $c' : 'Updated $a → $b, $c';
  String updateFailed(Object a) => _ru ? 'Обновление до $a не удалось' : 'The update to $a failed';
  String updateHeld(Object a) => _ru
      ? 'Отложены после неудачного обновления: $a'
      : 'Held back after a failed update: $a';
  String get updateIdle => _ru ? 'Нода сама не обновляется' : 'The node is not updating itself';
  String get updateLatest => _ru ? 'Обновить до последнего релиза' : 'Update to the latest release';
  String get updateNoOutcome => _ru
      ? 'Итога пока нет. Нода может ещё обновляться: загляните на вкладку статуса позже, там видно состояние обновления.'
      : 'No outcome yet. The node may still be updating: look at the status tab later, it shows the update\'s state.';
  String updatePatch(Object a, Object b) => _ru ? 'Новейший патч-релиз $a: $b' : 'Newest patch release of $a: $b';
  String get updateRemoteHelp => _ru
      ? 'На этой ноде обновление по запросу выключено. Его включает root на самой ноде: rayctl update remote on. До тех пор нода обновляется только командой rayctl update на ней.'
      : 'Updates by request are off on this node. Root turns them on there: rayctl update remote on. Until then the node updates only by rayctl update on it.';
  String get updateRemoteOff => _ru
      ? 'Обновление по запросу: выключено (включает root на ноде)'
      : 'Updates by request: off (root turns them on on the node)';
  String get updateRemoteOn => _ru ? 'Обновление по запросу: включено' : 'Updates by request: on';
  String updateRequested(Object a, Object b) => _ru
      ? 'Обновление до $a запросил $b, ждём ноду'
      : 'Update to $a asked by $b, waiting for the node';
  String updateRolledBack(Object a, Object b) => _ru
      ? 'Обновление до $a откатилось, снова работает $b'
      : 'The update to $a rolled back, $b runs again';
  String updateRunning(Object a, Object b) => _ru ? 'Идёт обновление $a → $b' : 'Updating $a → $b';
  String updateTo(Object a) => _ru ? 'Обновить до $a' : 'Update to $a';
  String get updateUnreachable => _ru
      ? 'Нода перезапускается и пока недоступна (обычно минута-другая); спрашиваем снова…'
      : 'The node is restarting and out of reach for now (a minute or two is usual); asking again…';
  String get updateVersion => _ru ? 'Обновить до версии…' : 'Update to a version…';
  String get updateVersionBad => _ru ? 'Версия пишется как vX.Y.Z' : 'A version is written vX.Y.Z';
  String get updateVersionHint => _ru ? 'vX.Y.Z, новее ноды' : 'vX.Y.Z, newer than the node';
  String get updateWaiting => _ru
      ? 'Обновление запрошено, ждём ноду…'
      : 'The update is asked for; waiting for the node…';
  String get userCreate => _ru ? 'Создать' : 'Create';
  String get userDays => _ru ? 'Срок, дней (0 — бессрочно)' : 'Valid for, days (0: no expiry)';
  String get userGb => _ru ? 'Лимит трафика, ГБ (0 — без лимита)' : 'Traffic limit, GB (0: no limit)';
  String get userName => _ru ? 'Имя' : 'Name';
  String get userNameRequired => _ru ? 'Нужно имя пользователя' : 'A user needs a name';
  String get userNew => _ru ? 'Новый пользователь' : 'New user';
  String get userNoServices => _ru
      ? 'На ноде пока нет сервисов: добавьте их на вкладке «Сервисы», затем выдайте пользователю'
      : 'No services on the node yet: add them on the Services tab, then give them to the user';
  String get userNote => _ru ? 'Заметка' : 'Note';
  String get usersHelp => _ru
      ? 'Пользователь получает ноду на устройстве по приглашению: откройте пользователя → «Пригласить устройство»'
      : 'A user gets the node on a device through an invite: open the user, then Invite a device';
  String get warnings => _ru ? 'Предупреждения ноды' : 'Node warnings';

  /// How long an invite holds, in words: an hour, a day, a week.
  List<String> get ttls => _ru ? const ['1 час', '1 сутки', '7 дней'] : const ['1 hour', '1 day', '7 days'];

  String get inviteFormChanged => _ru
      ? 'Форма изменилась, пока приглашение создавалось: оно отозвано. Создайте новое.'
      : 'The form changed while the invite was being made: it is withdrawn. Create a new one.';

  /// Opens the panel from the node's card.
  String get manage => _ru ? 'Управление узлом' : 'Manage the node';
  String get deleteUserTitle => _ru ? 'Удалить пользователя' : 'Delete the user';
  String get deleteServiceTitle => _ru ? 'Удалить сервис' : 'Delete the service';
  String get yes => _ru ? 'Да' : 'Yes';
}
