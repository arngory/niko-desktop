import 'dart:ui' show Locale;

import 'package:grpc/grpc.dart' show StatusCode;

import '../daemon/daemon.dart' show ChannelSkip, EchoOutcome, NatBehaviour, NodeChannel, NodeWay, TraceEnd, TraceNode, UdpMiss;
import '../platform/config_backup.dart' show BackupItem, BackupProblem;
import '../platform/links.dart' show LinksFileProblem;
import '../state/updates.dart' show UpdateProblem;

/// The window's words, in Russian and English. A stopgap: the texts move to the shared layer with Android's
/// (docs/ui/platforms.md, one file a language), and this file is then generated from it.
class NikoStrings {
  const NikoStrings._(this._ru);

  factory NikoStrings.of(Locale locale) => NikoStrings._(locale.languageCode == 'ru');

  final bool _ru;

  String get statusOff => _ru ? 'Отключено' : 'Disconnected';
  String get statusConnecting => _ru ? 'Подключение' : 'Connecting';
  String get statusOn => _ru ? 'Подключено' : 'Connected';
  String get statusStopping => _ru ? 'Отключение' : 'Disconnecting';
  String get statusError => _ru ? 'Ошибка' : 'Error';

  String get connect => _ru ? 'Подключить' : 'Connect';
  String get disconnect => _ru ? 'Отключить' : 'Disconnect';
  String get retry => _ru ? 'Повторить' : 'Retry';

  String get errorTitle => _ru ? 'Ошибка подключения' : 'Connection error';
  String get statusNotConnected => _ru ? 'Не подключено' : 'Not connected';

  /// What the window says of a Connect that failed, by the code the daemon answered it with (NikoService.Connect);
  /// the daemon's own sentence stands under it. The core's own error, which the daemon passes as it is, comes as
  /// UNKNOWN; DEADLINE_EXCEEDED and UNAVAILABLE are the window's own deadline and the link's (the daemon does not say
  /// them); any other code is the generic title.
  String connectFailure(int? code) => switch (code) {
        StatusCode.failedPrecondition =>
          _ru ? 'Подключиться нельзя: профиль или настройки не готовы' : 'Cannot connect: the profile or the settings are not ready',
        StatusCode.notFound => _ru ? 'Такого профиля нет' : 'There is no such profile',
        StatusCode.invalidArgument =>
          _ru ? 'Профиль или настройки не подошли для подключения' : 'The profile or the settings do not fit a connection',
        StatusCode.unimplemented =>
          _ru ? 'Этот профиль служба подключить не может' : 'The service cannot connect this profile',
        StatusCode.permissionDenied => _ru ? 'Службой владеет другой пользователь' : 'Another user owns the service',
        StatusCode.aborted => _ru ? 'Подключение прервано, повторите' : 'The connection was interrupted, try again',
        StatusCode.unknown => _ru ? 'Ядро не приняло конфиг или не запустилось' : 'The core refused the config or did not start',
        StatusCode.deadlineExceeded =>
          _ru ? 'Служба не ответила вовремя: подключение могло завершиться' : 'The service did not answer in time: the connection may have come up',
        StatusCode.unavailable => _ru ? 'Служба не отвечает' : 'The service does not answer',
        _ => errorTitle,
      };
  String get noServiceTitle => _ru ? 'Служба не установлена' : 'The service is not installed';
  String get serviceSilentTitle => _ru ? 'Служба не отвечает' : 'The service does not answer';
  String get serviceOfOther => _ru ? 'Службой пользуется другой пользователь' : 'Another user uses the service';
  String get serviceOfOtherText => _ru
      ? 'Служба на компьютере одна. Если забрать её, подключение другого пользователя закончится.'
      : 'The computer has one service. Taking it over ends the other user\'s connection.';
  String get takeOver => _ru ? 'Забрать' : 'Take over';
  String get withoutService => _ru ? 'Без службы' : 'Without the service';
  String get withoutServiceOffer => _ru
      ? 'Можно работать без службы: только режим «Прокси» и пока открыто окно. Профили у него свои.'
      : 'Niko can work without the service: in proxy mode alone, while the window is open. Its profiles are its own.';
  String get withoutServiceNow => _ru
      ? 'Без службы: только прокси, пока открыто окно'
      : 'Without the service: the proxy alone, while the window is open';
  String get withoutServiceFailed => _ru ? 'Niko без службы не запустился' : 'Niko did not start without the service';
  String get noConfigTitle => _ru ? 'Нет конфига' : 'No config';
  String get oldServiceTitle => _ru ? 'Служба Niko старее окна' : 'The Niko service is older than the window';
  String oldServiceText(int need, int have) =>
      _ru ? 'Нужен NikoService API $need, у службы — $have' : 'Needs NikoService API $need, the service has $have';

  String get sections => _ru ? 'Разделы' : 'Sections';
  String get sectionHome => _ru ? 'Главная' : 'Home';
  String get sectionCheck => _ru ? 'Проверка маршрута' : 'Route check';
  String get sectionConnections => _ru ? 'Соединения' : 'Connections';
  String get sectionLog => _ru ? 'Журнал' : 'Log';
  String get sectionNodes => _ru ? 'Узлы' : 'Nodes';

  String get groups => _ru ? 'Группы' : 'Groups';
  String get profilesSearch => _ru ? 'Поиск' : 'Search';
  String get profilesNotFound => _ru ? 'Ничего не найдено' : 'Nothing found';
  String get profilesSort => _ru ? 'Порядок' : 'Order';
  String get sortOwn => _ru ? 'Свой' : 'Own';
  String get sortName => _ru ? 'Имя' : 'Name';
  String get sortPing => _ru ? 'Пинг' : 'Ping';
  String cleanSilent(int count) => _ru ? 'Удалить неотвечающие: $count' : 'Delete those not answering: $count';
  String cleanRepeated(int count) => _ru ? 'Удалить повторы: $count' : 'Delete duplicates: $count';
  String cleanConfirm(int count) => _ru ? 'Удалить профили ($count)? Вернуть их будет нельзя' : 'Delete profiles ($count)? There is no way back';
  String get cleanDelete => _ru ? 'Удалить' : 'Delete';
  String get groupNew => _ru ? 'Новая группа' : 'New group';
  String get groupSettings => _ru ? 'Настройки группы' : 'Group settings';
  String get groupsUpdateAll => _ru ? 'Обновить все' : 'Update all';
  String groupsUpdated(int count) => _ru ? 'Обновлено групп: $count' : 'Groups updated: $count';
  String get groupName => _ru ? 'Название' : 'Name';
  String get groupNameNeeded => _ru ? 'Введите название' : 'Enter a name';
  String get groupNotSaved => _ru ? 'Не сохранено' : 'Not saved';
  String get groupLink => _ru ? 'Ссылка подписки' : 'Subscription link';
  String get groupAuto => _ru ? 'Обновлять по расписанию' : 'Update on a schedule';
  String get groupMinutes => _ru ? 'Раз в столько минут, не меньше 15' : 'Every so many minutes, 15 at least';
  String get groupMinutesNeeded => _ru ? 'Интервал — не меньше 15 минут' : 'The interval is 15 minutes at least';
  String get groupConnectedOnly => _ru ? 'Только при подключении' : 'Only while connected';
  String get groupOneOfEach => _ru ? 'Без повторов' : 'No duplicates';
  String get groupOneOfEachSub => _ru ? 'один профиль на каждый сервер' : 'one profile of each server';
  String get groupResolve => _ru ? 'Заменять имена серверов адресами' : 'Replace servers\' names with addresses';
  String get groupResolveSub => _ru ? 'имена разрешаются при каждом обновлении' : 'the names are resolved at each update';
  // as the phone's gs_pick_fastest, set_auto_switch
  String get groupBest => _ru ? 'Быстрейший профиль' : 'The fastest profile';
  String get groupBestSub => _ru
      ? 'Подключается вся группа, трафик идёт через профиль, который отвечает быстрее. Со следующего подключения'
      : 'The whole group connects, the traffic goes through the profile that answers soonest. From the next connection';
  // the phone's «Front proxy» and «Landing proxy», said by what they do
  String get groupFront => _ru ? 'Сначала через' : 'Through first';
  String get groupFrontSub => _ru ? 'профиль перед серверами группы' : 'a profile before the group\'s servers';
  String get groupLanding => _ru ? 'Выход через' : 'Out through';
  String get groupLandingSub => _ru ? 'профиль после серверов группы' : 'a profile after the group\'s servers';
  String get pickNone => _ru ? 'Нет' : 'None';
  String get pickGone => _ru ? 'Профиль удалён' : 'The profile was deleted';
  String get profileChain => _ru ? 'Цепочка' : 'Chain';
  String get chainHops => _ru ? 'Звенья' : 'Links';
  String get chainSub => _ru
      ? 'Трафик идёт через профили сверху вниз: к первому подключается этот компьютер, из последнего он выходит в интернет'
      : 'The traffic goes through the profiles from the top down: this computer connects to the first, it leaves to the internet from the last';
  String get chainNeeds => _ru ? 'Нужно хотя бы два профиля' : 'Two profiles are needed at the least';
  String get chainAdd => _ru ? 'Добавить профиль' : 'Add a profile';
  String get chainPick => _ru ? 'Профиль в цепочку' : 'A profile for the chain';
  String chainUp(String name) => _ru ? 'Поднять «$name» выше' : 'Move $name up';
  String chainRemove(String name) => _ru ? 'Убрать «$name» из цепочки' : 'Remove $name from the chain';
  String get profileShadowTlsSub => _ru
      ? 'Работает как звено: ставится в цепочку перед профилем Shadowsocks'
      : 'Works as a link: it stands in a chain before a Shadowsocks profile';
  String get groupAgent => _ru ? 'User-Agent, пусто — свой у Niko' : 'User-Agent, empty for Niko\'s own';
  String get groupDelete => _ru ? 'Удалить группу' : 'Delete the group';
  String get groupDeleteSure => _ru ? 'Да, удалить' : 'Yes, delete';
  String groupDeleteConfirm(int count) =>
      _ru ? 'Вместе с группой удалятся её профили: $count' : 'Its profiles are deleted with it: $count';
  String get groupOwn => _ru ? 'Свои профили' : 'My profiles';
  String groupOwnSub(int count) => _ru ? 'вручную и по ссылкам · $count' : 'by hand and from links · $count';
  String groupBasicSub(int count) => _ru ? 'своя группа · $count' : 'own group · $count';
  String groupSubscriptionSub(int count) => _ru ? 'подписка · $count' : 'subscription · $count';
  String get changeNotTaken => _ru
      ? 'С этим изменением подключиться не вышло: соединение работает как раньше'
      : 'It did not connect with this change: the connection goes on as before';
  String get mainNothingYet => _ru ? 'Подключаться пока не к чему' : 'There is nothing to connect to yet';
  String get mainNothingYetText => _ru
      ? 'Добавьте узел или подписку: ссылкой, файлом или QR-кодом'
      : 'Add a node or a subscription: a link, a file or a QR code';
  String get mainNoneSelected => _ru ? 'Профиль не выбран' : 'No profile is chosen';
  String get mainNoneSelectedText => _ru ? 'Нажмите на нужный в списке узлов' : 'Press the one you want in the list of nodes';
  String get mainPick => _ru ? 'Выбрать' : 'Choose';
  String get addFromLink => _ru ? 'Добавить узел или подписку' : 'Add a node or a subscription';
  String get groupEmpty => _ru ? 'В группе нет профилей' : 'No profiles in this group';
  String get profilesList => _ru ? 'Профили группы' : 'The group\'s profiles';
  String get storeUnreachable => _ru ? 'Профили не прочитаны' : 'The profiles were not read';
  String get storeNoLink => _ru ? 'Нет связи со службой' : 'No link to the service';
  String get add => _ru ? 'Добавить' : 'Add';
  String get addOverline => _ru ? 'Добавление' : 'Adding';
  String get addTitle => _ru ? 'Вставьте ссылку' : 'Paste a link';
  String get addSub => _ru
      ? 'На узел, подписку или профили, по одной в строке'
      : 'To a node, a subscription or profiles, one a line';
  String get addField => _ru ? 'Ссылка' : 'Link';
  String get addPaste => _ru ? 'Вставить' : 'Paste';
  String get addFromFile => _ru ? 'Из файла…' : 'From a file…';
  String get addFileTitle => _ru ? 'Файл со ссылками или конфигами' : 'A file of links or configs';
  String get addFileFilter =>
      _ru ? 'Ссылки, WireGuard (.conf, .zip), Clash, JSON, картинка с QR-кодом' : 'Links, WireGuard (.conf, .zip), Clash, JSON, a picture of a QR code';
  String addFileChosen(String name) => _ru ? 'Файл $name' : 'The file $name';
  String addFileSize(int bytes) => bytes < 1024
      ? (_ru ? '$bytes Б' : '$bytes B')
      : (_ru ? '${(bytes / 1024).ceil()} КиБ' : '${(bytes / 1024).ceil()} KiB');
  String get addFileClear => _ru ? 'Убрать файл' : 'Remove the file';
  String get allFiles => _ru ? 'Все файлы' : 'All files';
  String get addNoQr => _ru ? 'На картинке не нашёлся QR-код' : 'No QR code found in the picture';
  String get addFileFailed => _ru ? 'Файл не прочитан' : 'The file was not read';
  String addFileProblem(LinksFileProblem problem, {int cap = 1024 * 1024}) => switch (problem) {
        LinksFileProblem.notAFile => _ru ? 'Это не файл' : 'This is not a file',
        LinksFileProblem.tooLarge => _ru
            ? 'Файл больше ${(cap / (1024 * 1024)).ceil()} МиБ'
            : 'The file is over ${(cap / (1024 * 1024)).ceil()} MiB',
        LinksFileProblem.notText => _ru ? 'В файле не текст UTF-8' : 'The file is not UTF-8 text',
      };
  String get addLinkCame => _ru ? 'Ссылка из другой программы' : 'A link from another program';
  String get addLinkCameText => _ru
      ? 'Ничего не добавлено. Проверьте, что в ней, и нажмите «Добавить»'
      : 'Nothing is added yet. Check what it holds, then press Add';
  String addFound(int count) => _ru ? 'Профилей в ссылке: $count' : 'Profiles in the link: $count';
  String addButton(int count) => _ru ? 'Добавить: $count' : 'Add $count';
  String get addSubscriptionFound => _ru ? 'Это ссылка подписки' : 'This is a subscription\'s link';
  String get addSubscriptionText => _ru
      ? 'Добавится группа подписки, профили придут с её первым обновлением'
      : 'A group of the subscription is added, its profiles come with its first update';
  String get addSubscriptionButton => _ru ? 'Добавить подписку' : 'Add the subscription';
  String get addNodeInvite => _ru ? 'Приглашение узла' : 'A node\'s invite';
  String get addNodeDevice => _ru ? 'Пакет устройства узла' : 'A node\'s device package';
  String addNodeInviteText(String host) => _ru
      ? 'Компьютер зарегистрируется на узле $host и получит его способы подключения'
      : 'This computer registers with the node $host and gets its ways to connect';
  String addNodeDeviceText(String host) =>
      _ru ? 'Узел $host добавится с этим пакетом устройства' : 'The node $host is added with this device package';
  String addNodeName(String name) => _ru ? 'имя узла: $name' : 'the node\'s name: $name';
  String addNodeExpires(String at) => _ru ? 'приглашение действует до $at' : 'the invite works until $at';
  String get addNodeReplaces => _ru
      ? 'Этот узел уже добавлен: у устройства будет новый ключ, его группа и профили останутся'
      : 'This node is added already: the device gets a new key, its group and profiles stay';
  String addNodeMoved(String known, String host) => _ru
      ? 'Узел добавлен с адресом $known, приглашение — на $host. Узел мог переехать; если ссылка не от его администратора, не добавляйте'
      : 'The node is added with the address $known, the invite is for $host. The node may have moved; if the link is not its administrator\'s, do not add it';
  String get addNodePin => _ru ? 'PIN приглашения' : 'The invite\'s PIN';
  String get addNodePinHint => _ru ? '6 цифр от администратора узла' : '6 digits from the node\'s administrator';
  String get addNodePinFormat => _ru ? 'PIN — 6 цифр' : 'The PIN is 6 digits';
  String addNodePinWrong(int left) =>
      _ru ? 'PIN неверный, попыток осталось: $left' : 'The PIN is wrong, tries left: $left';
  String addNodePinLeft(int left) => _ru ? 'Попыток: $left' : 'Tries: $left';
  String get addNodeButton => _ru ? 'Добавить узел' : 'Add the node';
  String get addNodeRegistering => _ru ? 'Регистрация на узле…' : 'Registering with the node…';
  String groupNodeSub(int count) => _ru ? 'узел · $count' : 'node · $count';
  String get nodeNever => _ru ? 'подписка ещё не получена' : 'no subscription yet';
  String nodeUpdated(String at) => _ru ? 'обновлено $at' : 'updated $at';
  String nodeNext(String at) => _ru ? 'следующее обновление $at' : 'next update $at';
  String get nodeSigned => _ru
      ? 'Подписка заверена ключами узла ed25519 и ML-DSA-65, обе подписи проверены'
      : 'The subscription is signed by the node\'s ed25519 and ML-DSA-65 keys, both signatures checked';
  String nodeTraffic(String used, String limit) => _ru ? 'трафик $used из $limit' : 'traffic $used of $limit';
  String nodeTrafficReset(String at) => _ru ? 'сброс $at' : 'reset $at';
  String nodeTrafficExhausted(String at) => _ru
      ? 'трафик израсходован, профили вернутся $at'
      : 'the traffic is used up, the profiles come back $at';
  String get nodeTrafficExhaustedAdmin =>
      _ru ? 'трафик израсходован: лимит поднимает администратор' : 'the traffic is used up: the administrator raises the limit';
  String nodeExpires(String at) => _ru ? 'подписка действует до $at' : 'the subscription holds until $at';
  String nodeExpired(String at) => _ru ? 'подписка истекла $at' : 'the subscription expired $at';
  String get nodeRefused => _ru
      ? 'Узел отказал этому устройству: добавьте узел заново по новому приглашению'
      : 'The node refused this device: add it again by a new invite';
  String nodeFailing(int times) => _ru ? 'обновление не проходит: $times раз подряд' : 'the update fails: $times times in a row';
  String nodeClock(int skew) => _ru
      ? 'часы компьютера расходятся с узлом на $skew с: подключение по SPA не пройдёт'
      : 'this computer\'s clock is $skew s off the node\'s: SPA will fail';
  String nodeMinVersion(String version) =>
      _ru ? 'узел требует Niko $version или новее' : 'the node requires Niko $version or later';
  String get nodeUnreadable => _ru
      ? 'Ключи узла запечатаны на другом компьютере: добавьте узел заново по новому приглашению'
      : 'The node\'s keys were sealed on another computer: add it again by a new invite';
  String get mainNode => _ru ? 'Узел' : 'Node';
  String get mainBestNow => _ru ? 'Быстрейший сейчас' : 'The fastest now';
  String get mainThrough => _ru ? 'Трафик идёт через' : 'Traffic goes through';
  // D-MAIN-18, D-MAIN-03/14: the connection test and the exit address (the Android app's words)
  String get mainCheck => _ru ? 'Проверить соединение' : 'Check connection';
  String get mainExitAddress => _ru ? 'Адрес выхода' : 'Exit address';
  String get mainChecking => _ru ? 'Проверяем…' : 'Checking…';
  String get mainExitMessage => _ru
      ? 'Спросить у сервиса определения адреса через работающий профиль, с какого адреса и из какой страны выходит '
            'ваше соединение. Сервис узнает адрес ноды и время запроса. Ничего не отправляется, пока вы не нажмёте '
            '«Спросить».'
      : 'Ask a lookup service, through the running profile, which address and country your connection leaves from. '
            'The service learns the node\'s address and when you asked. Nothing is sent until you press Ask.';
  String get mainExitService => _ru ? 'Сервис' : 'Service';
  String get mainExitNotice => _ru ? 'Сервис узнает адрес ноды' : 'The service learns the node\'s address';
  String get mainExitAsk => _ru ? 'Спросить' : 'Ask';
  String get mainResults => _ru ? 'Проверка' : 'Check';
  String get mainConnection => _ru ? 'Соединение' : 'Connection';
  String mainExitAnswered(String service) => _ru ? 'Ответил $service' : 'Answered by $service';
  String mainExitFailed(String service, String why) => _ru ? '$service не ответил: $why' : '$service did not answer: $why';
  String get mainSelected => _ru ? 'Выбран' : 'Selected';
  String get mainSelectedNotConnected => _ru ? 'не подключён' : 'not connected';
  /// Under a naive profile of a node that takes proven phones only (app-attest-v1).
  String get nodeProvenOnly => _ru ? 'Узел не пускает неподтверждённые устройства' : 'The node takes proven devices only';
  String get lan => _ru ? 'Локальная сеть' : 'Local network';
  String lanTitle(String node) => _ru ? 'Локальная сеть: $node' : 'Local network: $node';
  String get lanHelp => _ru
      ? 'Ваши устройства на этом узле видят друг друга по имени через узел, со сквозным шифрованием (Yggdrasil). Другие пользователи узла их не видят, а устройство, которое себя не показывает, не видит и остальных.'
      : 'Your devices on this node reach each other by name through the node, encrypted end to end (Yggdrasil). Other users of the node see none of them, and a device that is not shown sees none either.';
  String get lanNotOffered => _ru
      ? 'Узел больше не даёт вам локальной сети: её включает администратор узла.'
      : 'The node offers you no local network any more: its administrator turns it on.';
  String get lanRefused => _ru
      ? 'Узел больше не принимает этот компьютер: нужно новое приглашение.'
      : 'The node refuses this computer: a new invite is needed.';
  String get lanExhausted => _ru
      ? 'Трафик на узле исчерпан: локальная сеть вернётся вместе с ним.'
      : 'The traffic on the node is used up: the local network comes back with it.';
  String get lanRestart => _ru
      ? 'Изменение ещё не действует в текущем подключении: Niko не смог его перезапустить. Чтобы оно подействовало сразу, подключитесь заново.'
      : 'The change does not hold in the running connection yet: Niko could not start it again. Connect again for it to hold at once.';
  String lanNodeError(String error) =>
      _ru ? 'Последнее обращение к узлу не удалось: $error' : 'The last request to the node failed: $error';
  String get lanNoProfile => _ru
      ? 'В подписке узла нет профиля Yggdrasil для сети: обратитесь к администратору узла.'
      : 'The node\'s subscription has no Yggdrasil profile for the network: ask its administrator.';
  String get lanWaiting => _ru
      ? 'Узел примет изменение в течение минуты, затем придёт список ваших устройств.'
      : 'The node takes the change within a minute; the list of your devices follows.';
  String lanRelay(int mbps) => _ru
      ? 'Через узел: до $mbps Мбит/с на все ваши устройства вместе.'
      : 'Through the node: up to $mbps Mbit/s for all your devices together.';
  String get lanRelayOff => _ru
      ? 'Узел не передаёт данные между вашими устройствами.'
      : 'The node carries nothing between your devices.';
  String get lanDirectTitle => _ru ? 'Без узла, в домашней сети' : 'Without the node, at home';
  String get lanDirect => _ru ? 'Напрямую в доверенной сети' : 'Directly in a trusted network';
  String get lanDirectSub => _ru
      ? 'Устройства в одной сети находят друг друга без узла'
      : 'Devices in one network find each other without the node';
  String get lanDirectActive => _ru
      ? 'Вы в доверенной сети: Niko ищет в ней ваши устройства.'
      : 'You are in a trusted network: Niko looks for your devices in it.';
  String get lanDirectIdle => _ru
      ? 'Вы в доверенной сети. Поиск начнётся, когда Niko подключён, а этот компьютер показан на узле.'
      : 'You are in a trusted network. The search begins once Niko is connected and this computer is shown on the node.';
  String get lanNoNetwork => _ru ? 'Сейчас компьютер не подключён к сети.' : 'This computer is in no network now.';
  String get lanUnknownNetwork => _ru
      ? 'Эту сеть нельзя надёжно отличить от других, поэтому доверять ей нельзя: у неё нет обычного домашнего роутера.'
      : 'This network cannot be told from others for certain, so it cannot be trusted: it has no usual home router.';
  String lanNetworkNow(String router) => _ru ? 'Сеть сейчас: роутер $router' : 'The network now: router $router';
  String lanNetworkN(int n) => _ru ? 'Домашняя сеть${n > 1 ? ' $n' : ''}' : 'Home network${n > 1 ? ' $n' : ''}';
  String get lanNetworkName => _ru ? 'Название сети' : 'The network\'s name';
  String get lanTrust => _ru ? 'Доверять этой сети' : 'Trust this network';
  String get lanTrustSub => _ru
      ? 'Только своей домашней: в ней видно, что здесь есть устройства Niko'
      : 'Only your own at home: others in it can see that there are Niko devices here';
  String get lanTrustedNow => _ru ? 'Вы сейчас в ней' : 'You are in it now';
  String get lanForget => _ru ? 'Забыть' : 'Forget';
  String get lanShow => _ru ? 'Показывать этот компьютер' : 'Show this computer';
  String get lanShowSub => _ru ? 'Только моим устройствам на этом узле' : 'Only to my devices on this node';
  String lanDevices(int count) => _ru ? 'Мои устройства · $count' : 'My devices · $count';
  String get lanNone => _ru ? 'Других ваших устройств пока не видно' : 'No other device of yours is shown yet';
  String lanCopied(String host) => _ru ? '$host — скопировано' : '$host copied';
  String get lanPorts => _ru ? 'Порты, открытые моим устройствам' : 'Ports open to my devices';
  String get lanPortsHelp => _ru
      ? 'Например 22, 8000-8100; пусто — ни одного. Другие ваши устройства попадают на эти порты по адресу 127.0.0.1 этого компьютера, но никогда на порты самого Niko. Порты общие для всех узлов.'
      : 'For example 22, 8000-8100; empty: none. Your other devices reach these ports on this computer\'s 127.0.0.1, never Niko\'s own. They are the same for every node.';
  String get lanPortsSave => _ru ? 'Сохранить порты' : 'Save the ports';
  String get lanFailed => _ru ? 'Не получилось' : 'It did not work';

  String get nodeCheck => _ru ? 'Проверить канал' : 'Check the channel';
  String nodeCheckTitle(String name) => _ru ? 'Канал до узла «$name»' : 'The channel to “$name”';
  String get nodeCheckAbout => _ru
      ? 'Niko проверит из этой сети, отвечает ли узел, и измерит скорость и потери через каждый профиль. '
          'На профиль уйдёт до 30 секунд и до 8 МБ трафика.\n\n'
          'Если узел не умеет отвечать на такие проверки, данные скачиваются через него с speed.cloudflare.com, а запросы '
          'DNS идут на 1.1.1.1. Эти сервисы увидят адрес узла.'
      : 'Niko checks from this network whether the node answers, and measures the speed and the loss through each '
          'profile. A profile takes up to 30 seconds and 8 MB of traffic.\n\n'
          'Where the node cannot answer such checks itself, the data comes through it from speed.cloudflare.com, and DNS '
          'queries go to 1.1.1.1. These services see the node\'s address.';
  String get nodeCheckStart => _ru ? 'Проверить' : 'Check';
  String get nodeCheckAgain => _ru ? 'Проверить ещё раз' : 'Check again';
  String get nodeCheckStop => _ru ? 'Остановить' : 'Stop';
  String nodeCheckRunning(int done, int all) =>
      _ru ? 'Идёт проверка, готово профилей: $done из $all' : 'Checking, profiles done: $done of $all';
  String get nodeCheckFailed => _ru ? 'Проверка не удалась' : 'The check failed';
  String get nodeCheckNotOwner => _ru
      ? 'Проверять канал может только пользователь, который подключал Niko последним'
      : 'Only the user who connected Niko last can check the channel';
  String get nodeCheckBusy => _ru
      ? 'Уже идёт другая проверка профилей. Дождитесь её конца'
      : 'Another test of the profiles is running. Wait until it ends';
  String get nodeCheckCopy => _ru ? 'Скопировать результат' : 'Copy the result';
  String get nodeCheckCopied => _ru ? 'Результат скопирован' : 'The result is copied';
  String get nodeCheckWay => _ru ? 'Узел из этой сети' : 'The node from this network';
  String nodeCheckWayResult(NodeWay way) {
    if (way.error.isNotEmpty) return _ru ? 'Проверить не удалось: ${way.error}' : 'Could not be checked: ${way.error}';
    if (way.carrier.isEmpty) return _ru ? 'Не отвечает ни по UDP, ни по TCP' : 'No answer over UDP or TCP';
    final by = way.carrier.toUpperCase();
    final size = !way.udp
        ? ''
        : switch (way.udpMiss) {
            UdpMiss.busy => _ru
                ? '. Размер пакетов UDP не измерен: идёт другой замер этого устройства'
                : '. The size of UDP packets was not measured: another probe of this device runs',
            UdpMiss.spent => _ru
                ? '. Размер пакетов UDP не измерен: суточный объём замеров исчерпан'
                : '. The size of UDP packets was not measured: the day\'s volume of probes is spent',
            UdpMiss.notOpened => _ru ? '. Размер пакетов UDP не измерен' : '. The size of UDP packets was not measured',
            UdpMiss.measured when way.udpMtu == 0 => _ru ? '. Пакеты UDP не проходят' : '. UDP packets do not pass',
            UdpMiss.measured when way.udpMtu < 1200 => _ru
                ? '. Пакеты UDP проходят до ${way.udpMtu} байт: для QUIC мало, нужно 1200'
                : '. UDP packets pass up to ${way.udpMtu} bytes: too little for QUIC, which needs 1200',
            UdpMiss.measured =>
              _ru ? '. Пакеты UDP проходят до ${way.udpMtu} байт' : '. UDP packets pass up to ${way.udpMtu} bytes',
          };
    return (_ru ? 'Отвечает по $by' : 'Answers over $by') + size;
  }

  String nodeCheckChannelResult(NodeChannel c) {
    switch (c.skipped) {
      case ChannelSkip.none:
        break;
      case ChannelSkip.keyInUse:
        return _ru
            ? 'Не проверялся: профиль с Yggdrasil нельзя проверить, пока Niko подключён'
            : 'Not checked: a profile with Yggdrasil cannot be checked while Niko is connected';
      case ChannelSkip.nodeBusy:
        return _ru
            ? 'Не проверялся: узел занят другим замером этого устройства, или суточный объём замеров исчерпан'
            : 'Not checked: the node measures for another request of this device, or the day\'s volume is spent';
    }
    final speed = (c.kbps / 1000).toStringAsFixed(1);
    // a stall first: the download that stalled did not work either, and where it did is what tells a DPI
    final tcp = c.stalledAt >= 0
        ? (_ru ? 'TCP встаёт после ${c.stalledAt ~/ 1024} КБ' : 'TCP stalls after ${c.stalledAt ~/ 1024} KB')
        : !c.tcpOk
            ? (_ru ? 'TCP не работает: ${c.error}' : 'TCP does not work: ${c.error}')
            : (_ru
                ? 'TCP $speed Мбит/с, первый байт за ${c.firstByteMs} мс'
                : 'TCP $speed Mbit/s, the first byte in ${c.firstByteMs} ms');
    if (!c.udp) return tcp;
    final loss = c.udpLossPct.toStringAsFixed(0);
    final rtt = c.udpRttMs.toStringAsFixed(0);
    final udp = c.udpOk
        ? (_ru ? 'UDP: потери $loss %, задержка $rtt мс' : 'UDP: $loss % lost, $rtt ms round trip')
        : (_ru ? 'UDP не работает' : 'UDP does not work');
    return '$tcp. $udp';
  }

  String get nodeManage => _ru ? 'Управление узлом' : 'Manage the node';
  String get nodeDelete => _ru ? 'Удалить узел' : 'Remove the node';
  String nodeDeleteConfirm(String name) => _ru
      ? 'Удалить узел «$name» и его ключ устройства? Вернуть его можно только новым приглашением.'
      : 'Remove the node “$name” and its device key? It comes back only with a new invite.';
  String get nodeUpdateFailed => _ru ? 'Узел не обновлён' : 'The node was not updated';
  String get subscriptionUpdate => _ru ? 'Обновить' : 'Update';
  String get subscriptionUpdating => _ru ? 'Обновление…' : 'Updating…';
  String get subscriptionUpdateFailed => _ru ? 'Подписка не обновлена' : 'The subscription was not updated';
  String get subscriptionNever => _ru ? 'ещё не обновлялась' : 'not updated yet';
  String subscriptionUpdated(String at) => _ru ? 'обновлена $at' : 'updated $at';
  String subscriptionTraffic(String used, String total) => _ru ? '$used из $total' : '$used of $total';
  String subscriptionUsed(String used) => _ru ? 'израсходовано $used' : '$used used';
  String subscriptionExpires(String date) => _ru ? 'до $date' : 'until $date';
  String get addNothing => _ru ? 'Ссылок на профили не найдено' : 'No profile links found';
  String get addFailed => _ru ? 'Не добавлено' : 'Not added';
  String get cancel => _ru ? 'Отмена' : 'Cancel';
  String profileDelete(String name) => _ru ? 'Удалить «$name»' : 'Delete “$name”';
  String profileShare(String name) => _ru ? 'Скопировать ссылку на «$name»' : 'Copy the link to “$name”';
  String linkCopied(String name) => _ru ? 'Ссылка на «$name» скопирована' : 'The link to “$name” copied';
  String profileDeleted(String name) => _ru ? 'Профиль «$name» удалён' : 'Profile “$name” deleted';

  // the profile's editor (D-PROFILE-01…03): the bean's fields of the common types, its JSON for every type
  String profileEdit(String name) => _ru ? 'Изменить «$name»' : 'Edit “$name”';
  String get profileNew => _ru ? 'Новый профиль' : 'New profile';
  String get profileOverline => _ru ? 'Профиль' : 'Profile';
  String get profileTypeTitle => _ru ? 'Тип профиля' : 'The profile\'s type';
  String get profileTypeSub => _ru
      ? 'Сначала тип, затем его поля; профиль добавится в эту группу'
      : 'The type first, then its fields; the profile goes into this group';
  String get profileTypes => _ru ? 'Типы' : 'Types';
  String get profileName => _ru ? 'Название' : 'Name';
  String get profileServer => _ru ? 'Сервер' : 'Server';
  String get profilePort => _ru ? 'Порт' : 'Port';
  String get profilePorts => _ru ? 'Порты' : 'Ports';
  String get profileUser => _ru ? 'Пользователь' : 'User';
  String get profilePassword => _ru ? 'Пароль' : 'Password';
  String get profileMethod => _ru ? 'Метод шифрования' : 'Encryption method';
  String get profileVmessEncryption => _ru
      ? 'Шифрование: auto, aes-128-gcm, chacha20-poly1305, none, zero'
      : 'Encryption: auto, aes-128-gcm, chacha20-poly1305, none, zero';
  String get profileVlessEncryption => _ru ? 'Шифрование VLESS' : 'VLESS encryption';
  String get profileNone => _ru ? 'нет' : 'none';
  String get profileTransport => _ru ? 'Транспорт' : 'Transport';
  String get profileNetwork => _ru
      ? 'Сеть: tcp, ws, grpc, http, httpupgrade, xhttp, quic'
      : 'Network: tcp, ws, grpc, http, httpupgrade, xhttp, quic';
  String get profileHost => _ru ? 'Хост' : 'Host';
  String get profilePath => _ru ? 'Путь' : 'Path';
  String get profileGrpcService => _ru ? 'Имя сервиса gRPC' : 'gRPC service name';
  String get profileXhttpMode => _ru
      ? 'Режим XHTTP: auto, packet-up, stream-up, stream-one'
      : 'XHTTP mode: auto, packet-up, stream-up, stream-one';
  String get profileSecurity => _ru ? 'Защита' : 'Security';
  String get profileFingerprint =>
      _ru ? 'Отпечаток uTLS: chrome, firefox, safari…' : 'uTLS fingerprint: chrome, firefox, safari…';
  String get profileInsecure => _ru ? 'Не проверять сертификат' : 'Do not check the certificate';
  String get profileRealityKey => _ru ? 'Открытый ключ REALITY' : 'REALITY public key';
  String get profileRealityShortId => _ru ? 'Short ID REALITY' : 'REALITY short ID';
  String get profileUot => _ru ? 'UDP через TCP' : 'UDP over TCP';
  String get profileVersion => _ru ? 'Версия' : 'Version';
  String get profileProtocol => _ru ? 'Протокол' : 'Protocol';
  String get profileObfs => _ru ? 'Пароль обфускации' : 'Obfuscation password';
  String get profileSpeed => _ru ? 'Скорость' : 'Speed';
  String get profileUpload => _ru ? 'Отдача, Мбит/с' : 'Upload, Mbit/s';
  String get profileDownload => _ru ? 'Загрузка, Мбит/с' : 'Download, Mbit/s';
  String get profileHopInterval => _ru ? 'Смена порта, с' : 'Port hop interval, s';
  String get profileUdpRelay => _ru ? 'Передача UDP' : 'UDP relay';
  String get profileCongestion => _ru ? 'Управление перегрузкой' : 'Congestion control';
  String get profileLocalAddress => _ru ? 'Локальный адрес' : 'Local address';
  String get profilePrivateKey => _ru ? 'Закрытый ключ' : 'Private key';
  String get profilePeerKey => _ru ? 'Открытый ключ пира' : 'The peer\'s public key';
  String get profilePsk => _ru ? 'Общий ключ (PSK)' : 'Pre-shared key';
  String get profileTrojanGoNetwork => _ru ? 'Поверх TLS' : 'Over TLS';
  String get profileMux => _ru ? 'Мультиплексирование' : 'Multiplexing';
  String get profileTrojanGoSs => _ru ? 'Шифровать ещё и Shadowsocks' : 'Shadowsocks inside as well';
  String get profileMieruPattern => _ru ? 'Шаблон трафика (из ссылки mierus://)' : 'Traffic pattern (from a mierus:// link)';
  String get profileMieruMultiplexing => _ru ? 'Мультиплексирование' : 'Multiplexing';
  String get profileMieruHandshake => _ru ? 'Рукопожатие' : 'Handshake';
  String get profileMieruDefault => _ru ? 'обычное' : 'default';
  String get profileMieruOff => _ru ? 'нет' : 'off';
  String get profileMieruLow => _ru ? 'низкое' : 'low';
  String get profileMieruMiddle => _ru ? 'среднее' : 'middle';
  String get profileMieruHigh => _ru ? 'высокое' : 'high';
  String get profileMieruStandard => _ru ? 'с ответом' : 'standard';
  String get profileMieruNoWait => _ru ? 'без ожидания' : 'no wait';
  String get profileAuth => _ru ? 'Вход' : 'Authentication';
  String get profileAuthBy => _ru ? 'Чем входить' : 'With';
  String get profileAuthKey => _ru ? 'Ключ' : 'Key';
  String get profileKeyPassphrase => _ru ? 'Парольная фраза ключа' : 'The key\'s passphrase';
  String get profileSshHostKey => _ru ? 'Открытый ключ сервера' : 'The server\'s public key';
  String get profileJson => _ru ? 'JSON профиля' : 'The profile\'s JSON';
  String get profileJsonSub => _ru ? 'все поля, как их хранит служба' : 'every field, as the service keeps it';
  String get profileJsonOnly => _ru
      ? 'Для этого типа в окне нет формы: его поля — в JSON'
      : 'The window has no form for this type: its fields are in the JSON';
  String profileJsonBad(String why) => _ru ? 'JSON не читается: $why' : 'The JSON does not read: $why';
  String get profileJsonNotObject => _ru ? 'JSON профиля — объект { … }' : 'A profile\'s JSON is an object { … }';

  /// A refused NikoService.SaveProfile in the window's words by its code; the daemon's sentence goes under it.
  String profileSaveFailure(int? code) => switch (code) {
        StatusCode.invalidArgument => _ru
            ? 'Служба не приняла профиль: поле или значение не подходят его типу'
            : 'The service did not take the profile: a field or a value does not fit its type',
        StatusCode.notFound => _ru ? 'Профиля или группы больше нет' : 'The profile or the group is gone',
        StatusCode.failedPrecondition =>
          _ru ? 'В эту группу профиль сохранить нельзя' : 'The profile cannot be saved in this group',
        StatusCode.resourceExhausted => _ru ? 'Профилей слишком много' : 'There are too many profiles',
        StatusCode.permissionDenied => _ru ? 'Службой владеет другой пользователь' : 'Another user owns the service',
        StatusCode.unimplemented => _ru
            ? 'Служба старее окна: этого вызова у неё нет'
            : 'The service is older than the window: it has no such call',
        StatusCode.unavailable => _ru ? 'Служба не отвечает' : 'The service does not answer',
        _ => saveFailed,
      };

  // D-MAIN-08, -12, D-PROFILE-06: the profiles' test without a connection
  String get testAll => _ru ? 'Проверить все' : 'Test all';
  String get testUrl => _ru ? 'URL-тест' : 'URL test';
  String get testStop => _ru ? 'Остановить' : 'Stop';
  String get testFailed => _ru ? 'Проверка не удалась' : 'The test failed';
  String pingMs(int ms) => _ru ? '$ms мс' : '$ms ms';
  String get pingNoAnswer => _ru ? 'не отвечает' : 'no answer';
  String pingSemantics(int ms, int bars) => _ru ? 'пинг $ms мс, $bars из 3' : 'ping $ms ms, $bars of 3';
  String pingFailedSemantics(String why) => _ru ? 'не отвечает: $why' : 'no answer: $why';
  String get undo => _ru ? 'Вернуть' : 'Undo';
  String get view => _ru ? 'Вид интерфейса' : 'Interface view';
  String get viewSimple => _ru ? 'Простой' : 'Simple';
  String get viewAdvanced => _ru ? 'Расширенный' : 'Advanced';

  String get logCore => _ru ? 'Журнал ядра' : 'The core\'s log';
  String get logClear => _ru ? 'Очистить журнал' : 'Clear the log';
  String get logShown => _ru ? 'Что показывать' : 'What is shown';
  String get logAll => _ru ? 'Все' : 'All';
  String get logErrors => _ru ? 'Ошибки' : 'Errors';
  String get logNoErrors => _ru ? 'Ошибок нет' : 'No errors';
  String get logEmpty => _ru ? 'Журнал пуст' : 'The log is empty';
  String get logClearFailed => _ru ? 'Журнал не очищен' : 'The log was not cleared';
  String get logCopy => _ru ? 'Скопировать журнал' : 'Copy the log';
  String get logCopied => _ru ? 'Журнал скопирован' : 'The log is copied';
  String get logSave => _ru ? 'Сохранить журнал в файл' : 'Save the log to a file';
  String get tools => _ru ? 'Инструменты' : 'Tools';
  String get natTitle => _ru ? 'Поведение NAT' : 'NAT behaviour';
  String get stunServer => _ru ? 'STUN-сервер' : 'STUN server';
  String get stunDetect => _ru ? 'Определить' : 'Detect';
  String get stunNeedsCore =>
      _ru ? 'Проверка идёт через подключение: сначала подключитесь' : 'The check goes through the connection: connect first';
  String get stunFailed => _ru ? 'NAT не определён' : 'NAT not detected';
  String get stunStopped => _ru
      ? 'Подключение остановилось во время проверки: подключитесь и проверьте снова'
      : 'The connection stopped during the check: connect and check again';
  String get natAddress => _ru ? 'Внешний адрес' : 'External address';
  String get natMapping => _ru ? 'Сопоставление' : 'Mapping';
  String get natFiltering => _ru ? 'Фильтрация' : 'Filtering';
  String get natLatency => _ru ? 'Задержка' : 'Latency';
  String get natUnsupported => _ru ? 'сервер говорит только адрес' : 'the server tells the address only';
  String nat(NatBehaviour behaviour) => switch (behaviour) {
        NatBehaviour.endpointIndependent => _ru ? 'не зависит от адреса назначения' : 'independent of the destination',
        NatBehaviour.addressDependent => _ru ? 'зависит от адреса' : 'depends on the address',
        NatBehaviour.addressAndPortDependent => _ru ? 'зависит от адреса и порта' : 'depends on the address and port',
        NatBehaviour.unknown => _ru ? 'не определено' : 'not known',
      };
  // D-LOG-03: Ping and Trace, the tools beside the NAT's (the spec has no rows of their own for them yet)
  String get echoRun => _ru ? 'Запустить' : 'Run';
  String get echoStop => _ru ? 'Остановить' : 'Stop';
  String get ms => _ru ? 'мс' : 'ms';
  String get echoHost => _ru ? 'Адрес или имя' : 'Address or name';
  String get echoNeedsCore =>
      _ru ? 'Идёт через подключение: сначала подключитесь' : 'Goes through the connection: connect first';
  String get echoStopped => _ru
      ? 'Подключение остановилось во время запуска: подключитесь и запустите снова'
      : 'The connection stopped during the run: connect and run again';
  String get echoNoTarget => _ru ? 'Укажите адрес или имя' : 'Enter an address or a name';
  String get echoNoWayHint => _ru
      ? 'Ping и трассировка идут через узел профиля: в режиме прокси, если узел пропускает ICMP; в режиме VPN узел raycontrol — только при включённой настройке «ICMP через узел» (и ICMP на узле). Профиль WireGuard — всегда.'
      : 'Ping and trace go through the profile\'s node: in proxy mode where the node carries ICMP; in VPN mode a raycontrol node only with the setting "ICMP through the node" on (and ICMP on the node). A WireGuard profile always.';

  /// What the window says of a Ping or a Trace the daemon refused or ended with an error, by the code (the proto's
  /// list of Ping); the daemon's own sentence stands under it.
  String echoFailure(int? code, {required bool trace}) => switch (code) {
        StatusCode.invalidArgument => _ru ? 'Запрос не принят' : 'The request was refused',
        StatusCode.failedPrecondition =>
          _ru ? 'Через это подключение ICMP не идёт' : 'ICMP does not go through this connection',
        StatusCode.notFound => _ru ? 'У имени нет адреса' : 'The name has no address',
        StatusCode.deadlineExceeded => _ru ? 'DNS ядра не ответил вовремя' : 'The core\'s DNS did not answer in time',
        StatusCode.aborted => trace
            ? (_ru ? 'Трассировка прервана: ядро остановилось, или другая уже идёт' : 'The trace was interrupted: the core stopped, or another is running')
            : (_ru ? 'Пинг прерван: ядро остановилось' : 'The ping was interrupted: the core stopped'),
        StatusCode.permissionDenied => _ru ? 'Службой владеет другой пользователь' : 'Another user owns the service',
        StatusCode.unavailable => _ru ? 'Служба не отвечает' : 'The service does not answer',
        StatusCode.unimplemented => _ru ? 'Служба старее окна: этого вызова у неё нет' : 'The service is older than the window: it has no such call',
        _ => trace ? (_ru ? 'Трассировка не удалась' : 'The trace failed') : (_ru ? 'Пинг не удался' : 'The ping failed'),
      };

  /// A probe that was not a reply, in words ([code] is the ICMP code, [mtu] the largest packet that passes, 0: not said).
  String echoProblem(EchoOutcome outcome, {int code = 0, int mtu = 0}) => switch (outcome) {
        EchoOutcome.reply => '',
        EchoOutcome.timeout => _ru ? 'нет ответа' : 'no answer',
        EchoOutcome.unreachable => _ru ? 'недоступно (код $code)' : 'unreachable (code $code)',
        EchoOutcome.timeExceeded => _ru ? 'время жизни пакета истекло' : 'time to live exceeded',
        EchoOutcome.tooBig => mtu > 0
            ? (_ru ? 'пакет слишком велик (MTU $mtu)' : 'packet too big (MTU $mtu)')
            : (_ru ? 'пакет слишком велик' : 'packet too big'),
      };

  String get pingTitle => _ru ? 'Пинг' : 'Ping';
  String get pingCount => _ru ? 'Проб' : 'Count';
  String get pingBadCount => _ru ? 'Число проб — целое число' : 'The count is a whole number';
  String pingStart(String outbound, String type, int size, int ttl) =>
      _ru ? 'через $outbound ($type) · $size байт · TTL $ttl' : 'through $outbound ($type) · $size bytes · TTL $ttl';
  String pingEarlier(int count) => _ru ? 'Ещё $count выше' : '$count more above';
  String get pingSentReceived => _ru ? 'Отправлено / получено' : 'Sent / received';
  String get pingLoss => _ru ? 'Потери' : 'Loss';
  String get pingErrors => _ru ? 'Ответов с ошибкой' : 'Answered with an error';
  String get pingTimes => _ru ? 'Мин / сред / макс' : 'Min / avg / max';
  String get pingCut => _ru ? 'Остановлено: итог по ответам, которые успели прийти' : 'Stopped: the totals are of the answers that came';

  String get traceTitle => _ru ? 'Трассировка' : 'Trace';
  String traceStart(String outbound, String type, int cycles, int maxHops, int size) => _ru
      ? 'через $outbound ($type) · циклов $cycles · хопов до $maxHops · $size байт'
      : 'through $outbound ($type) · $cycles rounds · up to $maxHops hops · $size bytes';

  /// How the profile shows its node, which is hop 0 (TraceStart.node).
  String traceNode(TraceNode node) => switch (node) {
        TraceNode.sends => _ru
            ? 'Хоп 0 — сам узел: время до него по туннелю. Хоп 1 — первый маршрутизатор за узлом, пробы шлёт узел.'
            : 'Hop 0 is the node itself: the time to it through the tunnel. Hop 1 is the first router after the node, which sends the probes.',
        TraceNode.routes => _ru
            ? 'Хоп 0 — дальний конец туннеля: он сам отвечает на предел хопов 1. Хоп 1 — первый маршрутизатор за ним.'
            : 'Hop 0 is the tunnel\'s far end, which answers the hop limit 1 itself. Hop 1 is the first router after it.',
        TraceNode.none => _ru
            ? 'Узла на пути нет: выход шлёт с этого компьютера, хоп 1 — первый маршрутизатор отсюда.'
            : 'There is no node on the way: the outbound sends from this computer, hop 1 is its first router.',
      };
  String get traceNodeLabel => _ru ? 'узел' : 'node';
  String get traceSilent => _ru ? 'нет ответа' : 'no answer';
  String traceStats(int sent, double loss, String last, String avg, String best) => _ru
      ? 'потери ${percent(loss)} из $sent · посл. $last · сред. $avg · лучш. $best мс'
      : 'loss ${percent(loss)} of $sent · last $last · avg $avg · best $best ms';
  String traceStatsSilent(int sent) => _ru ? 'потери ${percent(100)} из $sent' : 'loss ${percent(100)} of $sent';
  String get traceCut => _ru
      ? 'Остановлено: таблица по пробам, исход которых успел прийти'
      : 'Stopped: the table is of the probes whose outcome came';

  /// How a trace's way ended, said at its last hop.
  String traceEnded(TraceEnd end, int hop, {required bool answered}) => switch (end) {
        TraceEnd.destination => _ru ? 'Назначение ответило на хопе $hop.' : 'The destination answered at hop $hop.',
        TraceEnd.unreachable => _ru
            ? 'Путь кончается на хопе $hop: маршрутизатор отвечает, что назначение недостижимо.'
            : 'The way ends at hop $hop: a router says the destination is unreachable.',
        TraceEnd.tooBig => _ru
            ? 'Путь кончается на хопе $hop: маршрутизатор отвечает, что проба слишком велика.'
            : 'The way ends at hop $hop: a router says the probe is too big.',
        TraceEnd.prohibited => _ru ? 'Ни одна проба не ушла: хопов нет.' : 'No probe was sent: there are no hops.',
        TraceEnd.none => answered
            ? (_ru
                ? 'Назначение не ответило: путь показан, пока кто-то отвечал.'
                : 'The destination did not answer: the way is shown as far as anyone answered.')
            : (_ru ? 'Никто не ответил: ни маршрутизатор за узлом, ни назначение.' : 'Nobody answered: no router after the node, and not the destination.'),
      };

  /// The destination answered the smallest hop limit there is (TraceSummary.first_limit_reached): this is no path.
  String traceFirstLimit(TraceNode node) => _ru
      ? (node == TraceNode.routes
          ? 'Оно ответило на пробу с пределом хопов 1: это сам дальний конец туннеля, или он отвечает за него и не маршрутизирует пробы дальше. Тогда это не путь.'
          : 'Оно ответило на пробу с пределом хопов 1: оно рядом с узлом, или узел не передаёт предел хопов. Тогда любое назначение выглядит как один хоп, и это не путь.')
      : (node == TraceNode.routes
          ? 'It answered the probe with the hop limit 1: it is the tunnel\'s far end itself, or that end answers for it and does not route the probes on. Then this is no path.'
          : 'It answered the probe with the hop limit 1: it is next to the node, or the node does not pass the hop limit on. Then every destination looks one hop away, and this is no path.');
  String percent(double value) {
    final text = value == value.truncateToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
    return _ru ? '$text %' : '$text%';
  }
  String get saved => _ru ? 'Сохранено' : 'Saved';
  String get saveFailed => _ru ? 'Не сохранено' : 'Not saved';
  String get reportCrash => _ru ? 'Прошлый запуск завершился сбоем' : 'The last run crashed';
  String get reportMemory => _ru ? 'Ядру не хватило памяти' : 'The core ran out of memory';
  String get reportSave => _ru ? 'Экспорт' : 'Export';
  String get reportFailed => _ru ? 'Отчёт не сохранён' : 'The report was not saved';

  String connectionsOpen(int count) => _ru ? 'открыто $count' : '$count open';
  String get connectionsList => _ru ? 'Открытые соединения' : 'Open connections';
  String get connectionsSearch => _ru ? 'Поиск' : 'Search';
  String get connectionsCloseAll => _ru ? 'Закрыть все' : 'Close all';
  String connectionClose(String name) => _ru ? 'Закрыть соединение с $name' : 'Close the connection to $name';
  String get connectionsIdle => _ru ? 'Подключение выключено' : 'Not connected';
  String get connectionsCloseFailed => _ru ? 'Соединение не закрыто' : 'The connection was not closed';
  String get rule => _ru ? 'правило' : 'rule';
  String get ruleFinal => _ru ? 'остальное' : 'final';

  String get development => _ru ? 'Разработка' : 'Development';
  String get service => _ru ? 'Служба' : 'Service';
  String get config => _ru ? 'Конфиг' : 'Config';
  String get session => _ru ? 'За сессию' : 'Session';

  String get sectionSettings => _ru ? 'Настройки' : 'Settings';
  String get settingsMenu => _ru ? 'Разделы настроек' : 'Settings sections';
  String get settingsUnread => _ru ? 'Настройки не прочитаны' : 'The settings were not read';
  String get settingsNotKept => _ru ? 'Не сохранено' : 'Not saved';
  String get save => _ru ? 'Сохранить' : 'Save';
  String get setGeneral => _ru ? 'Общие' : 'General';
  String get setTheme => _ru ? 'Тема' : 'Theme';
  String get themeSystem => _ru ? 'Как в системе' : 'As the system';
  String get themeLight => _ru ? 'Светлая' : 'Light';
  String get themeDark => _ru ? 'Тёмная' : 'Dark';
  String get setLanguage => _ru ? 'Язык' : 'Language';
  String get langSystem => _ru ? 'Как в системе' : 'As the system';
  String get setMode => _ru ? 'Режим' : 'Mode';
  String get setModeVpn => 'VPN';
  String get setModeProxy => _ru ? 'Прокси' : 'Proxy';
  String get setSystemProxy => _ru ? 'Системный прокси' : 'System proxy';
  String get setSystemProxySub => _ru ? 'В режиме прокси' : 'In proxy mode';
  String get setAutostart => _ru ? 'Запускать вместе с системой' : 'Start with the system';
  String get setAutostartSub =>
      _ru ? 'Окно Niko; служба запускается сама' : 'The Niko window; the service starts on its own';
  String get setAutostartFailed => _ru ? 'Автозапуск не изменён' : 'Autostart was not changed';
  String get setCloseToTray => _ru ? 'Закрывать в трей' : 'Close to the tray';
  String get setWithoutServiceSub => _ru
      ? 'Только режим «Прокси», пока открыто окно; профили и настройки отдельные от службы'
      : 'Proxy mode alone, while the window is open; its profiles and settings are apart from the service\'s';
  String get setWithoutServiceBusy => _ru ? 'Чтобы переключить, отключитесь' : 'Disconnect to switch';
  String get setCloseToTraySub => _ru
      ? 'Крестик прячет окно, значок в трее возвращает'
      : 'The close button hides the window, the tray icon brings it back';
  String get setCloseToTrayNone =>
      _ru ? 'Трея нет: крестик закрывает окно' : 'No tray here: the close button closes the window';
  String get setNotifications => _ru ? 'Уведомления о подключении' : 'Connection notifications';
  String get setLinks => _ru ? 'Открывать ссылки Niko в этом окне' : 'Open Niko links in this window';
  String get setLinksSub => _ru
      ? 'sn:// и приглашения узлов. Ссылка откроет «Добавление», добавится только после вашего нажатия'
      : 'sn:// and node invites. A link opens Adding; nothing is added until you press Add';
  String get setLinksFailed => _ru ? 'Обработчик ссылок не изменён' : 'The link handler was not changed';
  String setLinksTaken(List<String> schemes) => _ru
      ? 'Заняты другой программой, оставлены ей: ${schemes.join(', ')}'
      : 'Handled by another program, left to it: ${schemes.join(', ')}';

  /// The tray's menu (D-TRAY) and the notifications: the window's short words, a profile's name at most.
  String get trayShow => _ru ? 'Показать окно' : 'Show window';
  String get trayProfiles => _ru ? 'Профиль' : 'Profile';
  String get trayQuit => _ru ? 'Выйти' : 'Quit';
  String trayMode(String mode) => _ru ? 'Режим: $mode' : 'Mode: $mode';
  String get noticeOff => _ru ? 'Отключено' : 'Disconnected';
  String noticeOn(String profile) => profile.isEmpty ? statusOn : '$statusOn · $profile';
  String get setConnection => _ru ? 'Подключение' : 'Connection';
  String get setTun => _ru ? 'Реализация TUN' : 'TUN implementation';
  String get setMtu => 'MTU';
  String get setMtuHint => _ru ? 'От 1000 до 10000' : 'From 1000 to 10000';
  String get setIpv6 => 'IPv6';
  String get setIpv6Off => _ru ? 'Нет' : 'No';
  String get setIpv6On => _ru ? 'Да' : 'Yes';
  String get setIpv6Prefer => _ru ? 'Сначала' : 'First';
  String get setIpv6Only => _ru ? 'Только' : 'Only';
  String get setInsecure => _ru ? 'Не проверять сертификаты' : 'Do not check certificates';
  String get setDangerous => _ru ? 'Опасно' : 'Dangerous';
  String get setProfileTraffic => _ru ? 'Трафик по профилям' : 'Traffic of each profile';
  String get setProfileTrafficSub => _ru
      ? 'Считать, сколько прошло через каждый профиль. Счётчики хранятся только на этом компьютере'
      : 'Count what goes through each profile. The counts stay on this computer';
  String groupTraffic(String traffic) => _ru ? 'Трафик группы: $traffic' : 'The group\'s traffic: $traffic';
  String get groupTrafficClear => _ru ? 'Сбросить' : 'Reset';
  String get setAutoSwitch => _ru ? 'Автосмена способов' : 'Switch ways automatically';
  String get setAutoSwitchSub => _ru
      ? 'Если способ узла перестал работать, подключится другой его способ, который работает'
      : 'When a node\'s way stops working, another of its ways that works is connected';
  String get setTestUrl => _ru ? 'Адрес проверки' : 'Test address';
  String get setTestUrlHint => _ru
      ? 'Его запрашивают проверка подключения и URL-тест. По умолчанию http://cp.cloudflare.com/'
      : 'What the connection\'s test and the URL test ask for. By default http://cp.cloudflare.com/';
  // as the phone's raycontrol_dnstt_resolver_help, raycontrol_masterdns_resolvers_help
  String get setDnsttResolver => _ru ? 'Резолвер dnstt' : 'dnstt resolver';
  String get setDnsttResolverHint => _ru
      ? 'Для узлов, которые оставляют выбор клиенту: auto или https://…/dns-query, tls://, tcp://, udp://. '
          'Действует со следующего подключения'
      : 'For nodes that leave the choice to the client: auto or https://…/dns-query, tls://, tcp://, udp://. '
          'Taken by the next connection';
  String get setMasterDnsResolvers => _ru ? 'Резолверы MasterDnsVPN' : 'MasterDnsVPN resolvers';
  String get setMasterDnsResolversHint => _ru
      ? 'Для узлов, которые оставляют выбор клиенту: auto — резолверы этого компьютера; или по одному IP в строке. '
          'Их же берёт slipstream, первые четыре. Действует со следующего подключения'
      : 'For nodes that leave the choice to the client: auto, this computer\'s resolvers, or an IP a line. Slipstream '
          'takes the first four of them. Taken by the next connection';
  // as the phone's set_honest_*
  String get setHonest => _ru ? 'Честное подключение' : 'Honest connect';
  String get setHonestSub => _ru
      ? 'Программа узнаёт об отказе сайта сразу, а не по обрыву'
      : 'A program hears of a site\'s refusal at once, not by a broken connection';
  String honestSub(String? off) => switch (off) {
        null => _ru ? 'Действует ли, станет видно при следующем подключении' : 'The next connection tells whether it holds',
        '' => _ru ? 'Действует' : 'It holds',
        _ => (_ru ? 'Не действует: ' : 'It does not hold: ') +
            switch (off) {
              'NODE' => _ru ? 'у узла нет niko-ack' : 'the node has no niko-ack',
              'STACK' => _ru ? 'нужен стек gVisor' : 'it needs the gVisor stack',
              'PROXY_MODE' => _ru ? 'режим прокси и правила по имени' : 'proxy mode with rules by name',
              'FAKE_DNS_OFF' => _ru ? 'FakeIP выключен' : 'FakeIP is off',
              'CUSTOM_JSON' => _ru ? 'свой JSON меняет DNS или сниффинг' : 'your JSON changes the DNS or the sniffing',
              'PROTOCOL_RULE' => _ru ? 'правило по протоколу' : 'a rule by protocol',
              'SYSTEM_DNS' => _ru ? 'правила узла по имени' : 'the node\'s rules by name',
              _ => off,
            },
      };
  String get setDns => _ru ? 'DNS и маршрут' : 'DNS and routing';
  String get setRemoteDns => _ru ? 'Удалённый DNS' : 'Remote DNS';
  String get setDirectDns => _ru ? 'Прямой DNS' : 'Direct DNS';
  String get setDnsHint => _ru ? 'Сервер: https://, tls://, quic://, udp:// или local' : 'A server: https://, tls://, quic://, udp:// or local';
  String get setRemoteDnsHint => _ru
      ? 'По серверу в строке: https://, tls://, quic:// или udp://. Когда сервер не отвечает или отвечает ошибкой, спрашивается следующий'
      : 'A server a line: https://, tls://, quic:// or udp://. When a server fails or keeps silent, the next one is asked';
  String get setFakeIp => 'FakeIP';
  String get setInVpn => _ru ? 'В режиме VPN' : 'In VPN mode';
  String get setStrategy => _ru ? 'Стратегия доменов' : 'Domain strategy';
  String get setStrategyRemote => _ru ? 'Для удалённого DNS' : 'For the remote DNS';
  String get setStrategyDirect => _ru ? 'Для прямого DNS' : 'For the direct DNS';
  String get setStrategyServer => _ru ? 'Для адресов серверов' : 'For the servers\' addresses';
  String get setStrategyMixed => _ru ? 'разные' : 'mixed';
  String strategy(String value) => switch (value) {
        'prefer_ipv4' => _ru ? 'IPv4 сначала' : 'IPv4 first',
        'prefer_ipv6' => _ru ? 'IPv6 сначала' : 'IPv6 first',
        'ipv4_only' => _ru ? 'Только IPv4' : 'IPv4 only',
        'ipv6_only' => _ru ? 'Только IPv6' : 'IPv6 only',
        _ => _ru ? 'Авто' : 'Auto',
      };
  String get setOptimisticCache => _ru ? 'Оптимистичный кэш' : 'Optimistic cache';
  String get setLanDirect => _ru ? 'Локальная сеть напрямую' : 'The LAN direct';
  // as the phone's set_dns_routing, set_rule_sets_update
  String get setDnsRouting => _ru ? 'DNS-маршрутизация' : 'DNS routing';
  String get setDnsRoutingSub => _ru
      ? 'Домены правила — через DNS его пути: «Обход» — через прямой DNS'
      : 'A rule\'s domains through its way\'s DNS: «Bypass» through the direct DNS';
  String get setRuleSetsUpdate => _ru ? 'Обновление наборов правил' : 'Rule sets update';
  String hoursEvery(String hours) => _ru ? 'раз в $hours ч' : 'every $hours h';
  String get setRuleSetsUpdateHint =>
      _ru ? 'Через сколько часов скачивать наборы снова: от 1 до 720' : 'Hours between the rule sets\' downloads: 1 to 720';
  String get setInbound => _ru ? 'Вход для других программ' : 'Inbound for other programs';
  String get setInboundMenu => _ru ? 'Вход для программ' : 'Inbound';
  String get setLogin => _ru ? 'Пользователь и пароль' : 'User and password';
  String get setLoginNone => _ru ? 'не заданы' : 'not set';
  String get setLoginSet => _ru ? 'заданы' : 'set';
  String get setLoginHint =>
      _ru ? 'Без пароля вход открыт. Пустой пользователь — user' : 'With no password, no login is asked. An empty user is “user”';
  String get setLanAccess => _ru ? 'Пускать из локальной сети' : 'Let the LAN in';
  // NikoService's forwards (arngory/niko#267): the desktop's own
  String get setForwards => _ru ? 'Перенаправления портов' : 'Port forwards';
  String get setForwardsNone => _ru ? 'нет' : 'none';
  String forwardsCount(int count) => _ru ? 'строк: $count' : (count == 1 ? '1 line' : '$count lines');
  String get setForwardsHint => _ru
      ? 'По одной в строке: tcp|udp|both:ПОРТ=ХОСТ:ПОРТ — порт на этом компьютере (127.0.0.1 и ::1) ведёт через узел '
          'на хост. С паролем входа UDP только своему пользователю; всем — слово any-local-user в конце строки'
      : 'One a line: tcp|udp|both:PORT=HOST:PORT, a port on this computer (127.0.0.1 and ::1) to the host through the '
          'node. With the inbound\'s password, UDP is its user\'s alone; for every local user, any-local-user at the end';
  // as the phone's inbound_lan_sub: the port open to the network always asks for a login
  String get setLanAccessSub => _ru ? 'Только с пользователем и паролем' : 'Only with the user and the password';
  String get copied => _ru ? 'Скопировано' : 'Copied';
  String get copy => _ru ? 'Копировать' : 'Copy';
  String get setExperiments => _ru ? 'Опыты' : 'Experiments';
  String get setRefuseQuic => _ru ? 'QUIC → TCP на потоковых профилях' : 'QUIC → TCP on stream profiles';
  String get setNoPingReply => _ru ? 'Не отвечать на ping за сервер' : 'No ping reply for the server';
  // as the phone's set_icmp_node
  String get setIcmpNode => _ru ? 'ping через узел' : 'ping through the node';
  String get setIcmpNodeSub => _ru
      ? 'Где узел это умеет: ping и traceroute из VPN идут на узел'
      : 'Where the node can: the VPN\'s ping and traceroute go to the node';
  // as the phone's Yggdrasil page (set_ygg_*)
  String get setMesh => _ru ? 'Свой узел Yggdrasil' : 'A Yggdrasil node of your own';
  String get setMeshSub => _ru
      ? 'Адреса 200::/7 откроются через сеть Yggdrasil. Действует со следующего подключения'
      : 'The addresses of 200::/7 open through the Yggdrasil mesh. It holds from the next connection';
  String get setMeshPeers => _ru ? 'Пиры' : 'Peers';
  String get setMeshPeersHint => _ru
      ? 'По одному в строке: tls://host:port, tcp://, quic://, ws://, wss://. Каждый пир видит адрес этого компьютера. Публичные пиры: github.com/yggdrasil-network/public-peers'
      : 'One per line: tls://host:port, tcp://, quic://, ws://, wss://. Each peer sees this computer\'s address. Public peers: github.com/yggdrasil-network/public-peers';
  String get setMeshViaProxy => _ru ? 'Пиры через прокси' : 'Peers through the proxy';
  String get setMeshViaProxySub => _ru
      ? 'Пиры увидят адрес сервера, а не этого компьютера'
      : 'The peers see the server\'s address, not this computer\'s';
  String get setMeshChrome => _ru ? 'TLS как у Chrome' : 'TLS as Chrome\'s';
  String get setMeshPorts => _ru ? 'Порты, открытые всей сети' : 'Ports open to the whole mesh';
  String get setMeshPortsHint => _ru
      ? 'Например 22, 8000-8100; пусто — ни одного. На эти порты по адресу 127.0.0.1 попадёт любой участник сети Yggdrasil: открывайте только то, что само спрашивает вход. Изменение, в том числе закрытие порта, подействует со следующего подключения.'
      : 'For example 22, 8000-8100; empty: none. Anybody in the Yggdrasil mesh reaches these ports on 127.0.0.1: open only what asks for a login itself. A change, a port closed too, holds from the next connection.';
  String get setMeshNone => _ru ? 'нет' : 'none';
  String get setMeshAddress => _ru ? 'Адрес в сети' : 'Address in the mesh';
  // as the phone's DpiScreen (set_dpi_direct, dpi_*)
  String get setDpiDirect => _ru ? 'Обход DPI для прямых соединений' : 'DPI bypass for direct connections';
  String get setDpiAbout => _ru
      ? 'Режет первый пакет прямого соединения, чтобы DPI не прочёл имя сайта. Действует на правила «Обход», у которых включён «Обход DPI»'
      : 'Cuts the first packet of a direct connection so that DPI misses the site\'s name. It works on the «Bypass» rules '
          'that have «DPI bypass» on';
  String get dpiTitle => _ru ? 'Обход DPI' : 'DPI bypass';
  String get dpiMode => _ru ? 'Режим' : 'Mode';
  String get dpiOff => _ru ? 'Выкл.' : 'Off';
  String get dpiPreset => _ru ? 'Готовая' : 'Ready-made';
  String get dpiCustom => _ru ? 'Своя' : 'Own';
  String get dpiStrategy => _ru ? 'Стратегия' : 'Strategy';
  String dpiPresetName(String preset) => switch (preset) {
        'tlsrec_sni' => _ru ? 'Записи TLS у SNI' : 'TLS records at SNI',
        'split_sni' => _ru ? 'Разрез у SNI' : 'Split at SNI',
        'disoob_sld' => _ru ? 'OOB у SNI с перестановкой' : 'OOB at SNI, reordered',
        'disorder_1' => _ru ? 'Перестановка первого байта' : 'Reorder the first byte',
        _ => preset,
      };
  String get dpiCustomLabel => _ru ? 'Строка ByeDPI' : 'ByeDPI string';
  String get dpiCustomNone => _ru ? 'не задана' : 'not set';
  String get dpiCustomHelp => _ru
      ? '-s, -d, -o, -q, -r и -e с позициями ByeDPI: 1, -1, 1+s, 0+sm, 2+se, 1:3:5. Фейки (-f, -t), -A и строки nfqws пока не принимаются.'
      : '-s, -d, -o, -q, -r and -e with ByeDPI positions: 1, -1, 1+s, 0+sm, 2+se, 1:3:5. Fakes (-f, -t), -A and nfqws '
          'strings are not taken yet.';
  String get setSniffing => _ru ? 'Сниффинг' : 'Sniffing';
  String get setResolveDestination => _ru ? 'Разрешать адрес назначения' : 'Resolve the destination';
  String get setPrograms => _ru ? 'Программы' : 'Programs';
  String get setProgramsThrough => _ru ? 'Через Niko' : 'Through Niko';
  String get setProgramsAll => _ru ? 'Все' : 'All';
  String get setProgramsOnly => _ru ? 'Только выбранные' : 'Only chosen';
  String get setProgramsExcept => _ru ? 'Кроме выбранных' : 'All but chosen';
  String get setProgramsList => _ru ? 'Выбранные программы' : 'Chosen programs';
  String get setProgramsNone => _ru ? 'не выбраны' : 'none';
  String programsCount(int count) {
    if (!_ru) return count == 1 ? '1 program' : '$count programs';
    final tens = count % 100, ones = count % 10;
    final word = tens >= 11 && tens <= 14
        ? 'программ'
        : ones == 1
            ? 'программа'
            : ones >= 2 && ones <= 4
                ? 'программы'
                : 'программ';
    return '$count $word';
  }

  String get setProgramsHint => _ru
      ? 'По одной в строке: имя (firefox.exe) или полный путь. Остальные программы идут напрямую или через Niko'
      : 'One a line: a name (firefox.exe) or a full path. The other programs go direct or through Niko';
  String get programsRunning => _ru ? 'Выбрать из запущенных' : 'Pick from the running ones';
  String get programsSearch => _ru ? 'Найти программу' : 'Find a program';
  String get programsNoneFound => _ru ? 'Программ не найдено' : 'No programs found';
  String get setLog => _ru ? 'Журнал' : 'Log';
  String get setLogLevel => _ru ? 'Уровень журнала' : 'Log level';
  String get setAbout => _ru ? 'О программе и обновления' : 'About and updates';
  String get setAboutMenu => _ru ? 'О программе' : 'About';
  String get setUpdateKey => _ru ? 'Подпись обновлений' : 'Update signing key';

  // the window's own updates (Настройки → О программе, the main screen's note)
  String get updateCheck => _ru ? 'Проверить обновления' : 'Check for updates';
  String get updateChecking => _ru ? 'Проверяем…' : 'Checking…';
  String get updateNone => _ru ? 'У вас последняя версия' : 'You have the latest version';
  String get updateNoLink => _ru ? 'Нет связи со службой Niko' : 'No link to the Niko service';
  String get updateAuto => _ru ? 'Проверять обновления автоматически' : 'Check for updates automatically';
  String get updateAutoSub => _ru ? 'Раз в день и только при включённом соединении' : 'Once a day, only while connected';
  String updateNews(String version) => _ru ? 'Вышла версия $version' : 'Version $version is out';
  String get updateNewsText =>
      _ru ? 'Скачать её можно в настройках' : 'Download it in the settings';
  String get updateMore => _ru ? 'Открыть' : 'Open';
  String updateFetch(String version) => _ru ? 'Скачать версию $version' : 'Download version $version';
  String updateFetching(String version) => _ru ? 'Скачиваем версию $version' : 'Downloading version $version';
  String updateFetchingSub(String done, String size) =>
      _ru ? '$done из $size. Нажмите, чтобы отменить' : '$done of $size. Press to cancel';
  String updateInstall(String version) => _ru ? 'Установить версию $version' : 'Install version $version';
  String get updateInstallSub => _ru
      ? 'Соединение прервётся, окно закроется и через минуту откроется снова'
      : 'The connection will drop, the window will close and open again in a minute';
  String get updateInstalling => _ru ? 'Устанавливаем…' : 'Installing…';
  String get updateInstallingSub =>
      _ru ? 'Окно сейчас закроется и через минуту откроется снова' : 'The window is about to close and will open again in a minute';
  String updateOutcome(String version, bool installed) => installed
      ? (_ru ? 'Установлена версия $version' : 'Version $version is installed')
      : (_ru ? 'Версия $version не установилась' : 'Version $version was not installed');
  String get updateOutcomeRead => _ru ? 'Понятно' : 'Got it';
  String updateOutcomeText(bool installed, String why) => installed
      ? (_ru ? 'Профили и настройки на месте' : 'Your profiles and settings are in place')
      : why.isNotEmpty
          ? why
          : (_ru ? 'Работает прежняя версия. Попробуйте ещё раз в настройках' : 'The version before runs. Try again in the settings');
  String updateSaved(String version) => _ru ? 'Версия $version скачана' : 'Version $version is downloaded';
  String updateSavedSetup(String path) =>
      _ru ? 'Запустите файл $path: он сам закроет Niko' : 'Run $path: it closes Niko by itself';
  String updateSavedPortable(String path) => _ru
      ? 'Закройте Niko, распакуйте $path в новую папку и откройте niko.exe оттуда. Профили и настройки останутся'
      : 'Close Niko, unpack $path into a new folder and open niko.exe there. Your profiles and settings stay';
  String updateSavedDeb(String command) =>
      _ru ? 'Нажмите, чтобы скопировать команду для терминала: $command' : 'Press to copy the command for a terminal: $command';
  String get updateCopied => _ru ? 'Команда скопирована' : 'The command is copied';
  String updatePage(String version) => _ru ? 'Что нового в версии $version' : 'What is new in version $version';
  String get updatePageSub => _ru ? 'Страница на GitHub, откроется в браузере' : 'A page on GitHub, opens in the browser';
  String updatePageFailed(Uri page) => _ru ? 'Браузер не открылся. Страница: $page' : 'No browser opened. The page: $page';
  String updateProblem(UpdateProblem problem, String detail) => switch (problem) {
        UpdateProblem.unreached => _ru
            ? 'GitHub не ответил. Подключитесь и попробуйте ещё раз'
            : 'GitHub did not answer. Connect and try again',
        UpdateProblem.signature => _ru
            ? 'Подпись не совпала, обновление не принято'
            : 'The signature does not match, the update was refused',
        UpdateProblem.anotherUser => _ru
            ? 'Сейчас Niko подключён у другого пользователя этого компьютера'
            : 'Niko is connected by another user of this computer now',
        UpdateProblem.busy => _ru
            ? 'Обновление уже скачивается, или вышла версия новее. Проверьте ещё раз'
            : 'The update is being downloaded already, or a newer one came out. Check again',
        UpdateProblem.limited => _ru
            ? 'GitHub временно не отвечает на запросы с этого адреса. Попробуйте через час'
            : 'GitHub takes no more requests from this address for now. Try again in an hour',
        UpdateProblem.noFolder => _ru ? 'Не нашлась папка, куда сохранить файл' : 'There is no folder to save the file into',
        UpdateProblem.notWritten => _ru ? 'Файл не записался. Проверьте место на диске' : 'The file was not written. Check the free space',
        UpdateProblem.notInstalled => _ru ? 'Обновление не установилось' : 'The update was not installed',
        UpdateProblem.other => detail,
      };

  // the configuration's backup (Настройки → Резервная копия)
  String get backupSection => _ru ? 'Резервная копия' : 'Backup';
  String get backupSave => _ru ? 'Сохранить в файл…' : 'Save to a file…';
  String get backupSaveSub => _ru
      ? 'Группы, подписки, профили, правила и часть настроек — в «Загрузки». '
          'В файле ключи профилей: храните его как пароль'
      : 'Groups, subscriptions, profiles, rules and some settings, into Downloads. The file holds the profiles\' keys: '
          'keep it as a password';
  String get backupSaveSubPick => _ru
      ? 'Группы, подписки, профили, правила и часть настроек — в папку, которую выберете. '
          'В файле ключи профилей: храните его как пароль'
      : 'Groups, subscriptions, profiles, rules and some settings, into a folder you choose. The file holds the '
          'profiles\' keys: keep it as a password';
  String get backupFolderTitle => _ru ? 'Папка для резервной копии' : 'A folder for the backup';
  String get backupFileTitle => _ru ? 'Файл резервной копии' : 'The backup file';
  String get backupFileFilter => _ru ? 'Резервная копия Niko' : 'Niko backup';
  String get backupLoad => _ru ? 'Загрузить из файла…' : 'Load from a file…';
  String get backupLoadSub => _ru
      ? 'Сначала покажет, что будет добавлено. Ничего не удаляется'
      : 'Shows first what would be added. Nothing is deleted';
  String get backupSaved => _ru ? 'Резервная копия сохранена' : 'The backup is saved';
  String backupSavedText(String path, String counts, int nodes, int other) => [
        path,
        counts,
        if (nodes > 0)
          _ru
              ? 'Без узлов raycontrol: $nodes (на другом компьютере нужно своё приглашение)'
              : 'Without raycontrol nodes: $nodes (another computer needs an invite of its own)',
        if (other > 0) _ru ? 'Не вошло: $other' : 'Left out: $other',
        _ru
            ? 'В файле ключи профилей: не пересылайте его'
            : 'The file holds the profiles\' keys: do not send it around',
      ].join('\n');
  String get backupNotSaved => _ru ? 'Резервная копия не сохранена' : 'The backup was not saved';
  String get backupLoadTitle => _ru ? 'Загрузить из файла' : 'Load from a file';
  String get backupPath => _ru ? 'Путь к файлу' : 'The file\'s path';
  String get backupPathHint => _ru
      ? 'Вставьте полный путь к файлу резервной копии (niko-backup-….json)'
      : 'Paste the full path of the backup file (niko-backup-….json)';
  String get backupCheck => _ru ? 'Проверить' : 'Check';
  String get backupApply => _ru ? 'Добавить' : 'Add';
  String get backupNotRead => _ru ? 'Файл не прочитан' : 'The file was not read';
  String get backupFailed => _ru ? 'Что-то пошло не так' : 'Something went wrong';
  String get backupNotLoaded => _ru ? 'Резервная копия не загружена' : 'The backup was not loaded';
  String get backupPreview => _ru ? 'Будет добавлено' : 'What will be added';
  String get backupGroups => _ru ? 'Группы' : 'Groups';
  String get backupSubscriptions => _ru ? 'Подписки' : 'Subscriptions';
  String get backupProfiles => _ru ? 'Профили' : 'Profiles';
  String get backupRules => _ru ? 'Правила' : 'Rules';
  String get backupSettings => _ru ? 'Настройки' : 'Settings';
  String get backupSettingsNone => _ru ? 'нет' : 'none';
  String get backupOn => _ru ? 'вкл.' : 'on';
  String get backupOff => _ru ? 'выкл.' : 'off';
  String get backupEmpty => _ru ? 'пусто' : 'empty';
  String backupSettingsSkipped(int count) => _ru
      ? 'Пропущено настроек не из списка переносимых: $count'
      : 'Settings skipped, not among those carried: $count';
  String get backupSecrets =>
      _ru ? 'В файле ключи и пароли профилей' : 'The file holds the profiles\' keys and passwords';
  String get backupSecretsText => _ru
      ? 'Загружайте только свой файл. После загрузки его можно удалить'
      : 'Load only a file of your own. Once loaded, it may be deleted';
  String get backupHowAdded => _ru
      ? 'Ничего не удаляется и не заменяется. Профили группы попадают в группу с тем же именем, если она есть; '
          'такой же профиль, подписка или правило второй раз не добавляются. Профили подписок придут с их обновлением'
      : 'Nothing is deleted or replaced. A group\'s profiles go into the group of the same name where there is one; '
          'the same profile, subscription or rule is not added twice. Subscriptions\' profiles come with their update';
  String get backupLoaded => _ru ? 'Резервная копия загружена' : 'The backup is loaded';
  String backupCounts({int groups = 0, int subscriptions = 0, int profiles = 0, int rules = 0, int settings = 0}) => [
        '$backupGroups: $groups',
        '$backupSubscriptions: $subscriptions',
        '$backupProfiles: $profiles',
        '$backupRules: $rules',
        '$backupSettings: $settings',
      ].join(' · ');
  String backupLoadedText(String counts, int existing, String refused) => [
        _ru ? 'Добавлено — $counts' : 'Added: $counts',
        if (existing > 0) _ru ? 'Уже были: $existing' : 'There already: $existing',
        if (refused.isNotEmpty) _ru ? 'Служба не приняла: $refused' : 'The service refused: $refused',
      ].join('\n');
  String backupItem(BackupItem item) => switch (item) {
        BackupItem.group => _ru ? 'группы' : 'groups',
        BackupItem.subscription => _ru ? 'подписки' : 'subscriptions',
        BackupItem.profile => _ru ? 'профили' : 'profiles',
        BackupItem.rule => _ru ? 'правила' : 'rules',
        BackupItem.setting => _ru ? 'настройки' : 'settings',
      };
  String backupProblem(BackupProblem problem) => switch (problem) {
        BackupProblem.noDaemon => _ru ? 'Нет связи со службой' : 'No link to the service',
        BackupProblem.noFolder => _ru ? 'Нет папки, куда сохранить' : 'No folder to save into',
        BackupProblem.notFound => _ru ? 'Такого файла нет' : 'There is no such file',
        BackupProblem.notFile => _ru ? 'Это не файл' : 'This is not a file',
        BackupProblem.tooLarge =>
          _ru ? 'Файл слишком большой для резервной копии' : 'The file is too large for a backup',
        BackupProblem.unreadable => _ru ? 'Файл не читается' : 'The file cannot be read',
        BackupProblem.notJson ||
        BackupProblem.notBackup =>
          _ru ? 'Это не резервная копия Niko' : 'This is not a Niko backup',
        BackupProblem.newerVersion =>
          _ru ? 'Копия другой версии: обновите Niko' : 'A backup of another version: update Niko',
        BackupProblem.malformed => _ru ? 'Файл повреждён' : 'The file is damaged',
      };

  String get inboundUser => _ru ? 'Пользователь' : 'User';
  String get inboundPort => _ru ? 'Порт' : 'Port';
  String get inboundPassword => _ru ? 'Пароль' : 'Password';

  String get sectionRules => _ru ? 'Правила' : 'Rules';
  String get rulesList => _ru ? 'Правила маршрутизации' : 'Route rules';
  String get rulesEmpty => _ru
      ? 'Правил нет: всё идёт через прокси'
      : 'No rules: everything goes through the proxy';
  String get rulesSub =>
      _ru ? 'Сверху вниз: первое подошедшее правило решает' : 'From the top: the first rule that matches decides';
  String get rulesUnread => _ru ? 'Правила не прочитаны' : 'The rules were not read';
  String get ruleAdd => _ru ? 'Новое правило' : 'New rule';
  String ruleDisplayName(int id) => _ru ? 'Правило $id' : 'Rule $id';
  String ruleUpLabel(String name) => _ru ? 'Поднять: $name' : 'Move up: $name';
  String ruleDownLabel(String name) => _ru ? 'Опустить: $name' : 'Move down: $name';
  String ruleDeleteLabel(String name) => _ru ? 'Удалить правило: $name' : 'Delete the rule: $name';
  String ruleEnabledLabel(String name) => _ru ? 'Включено: $name' : 'On: $name';
  String get ruleEdit => _ru ? 'Правило' : 'Rule';
  String get ruleName => _ru ? 'Название' : 'Name';
  String get ruleDomains => _ru ? 'Домены' : 'Domains';
  String get ruleDomainsHint => _ru
      ? 'По одному в строке: суффикс, full:, domain:, keyword:, regexp:; srs:https://… или rule-set:https://… — набор правил'
      : 'One a line: a suffix, full:, domain:, keyword:, regexp:; srs:https://… or rule-set:https://… a rule-set';
  String get ruleIp => 'IP';
  String get rulePort => _ru ? 'Порт' : 'Port';
  String get ruleSourcePort => _ru ? 'Порт источника' : 'Source port';
  String get ruleSource => _ru ? 'Адрес источника' : 'Source address';
  String get ruleProtocol => _ru ? 'Протокол' : 'Protocol';
  String get ruleNetwork => _ru ? 'Сеть' : 'Network';
  String get ruleNetworkBoth => 'TCP + UDP';
  String get rulePrograms => _ru ? 'Программы' : 'Programs';
  String get ruleProgramsHint =>
      _ru ? 'По одной в строке: имя (firefox.exe) или полный путь' : 'One a line: a name (firefox.exe) or a full path';
  String get ruleOutbound => _ru ? 'Куда' : 'Where';
  String get routeProxy => _ru ? 'Прокси' : 'Proxy';
  String get routeDirect => _ru ? 'Напрямую' : 'Direct';
  String get routeBlock => _ru ? 'Блок' : 'Block';
  String routeProfile(int id) => _ru ? 'Профиль $id' : 'Profile $id';
  String get ruleDpi => _ru ? 'Обход DPI' : 'DPI bypass';
  String get ruleDpiSub => _ru
      ? 'Стратегия из настроек на прямых соединениях этого правила'
      : 'The settings\' strategy on this rule\'s direct connections';
  String get ruleApps => _ru ? 'приложения телефона' : 'the phone\'s apps';
  String get ruleOwnJson => _ru ? 'свой JSON' : 'own JSON';
  String get ruleJson => _ru ? 'Свой JSON' : 'Own JSON';
  String get ruleJsonHint => _ru
      ? 'Поля правила sing-box: ложатся поверх полей выше. Пусто — ничего не добавлять'
      : 'Fields of a sing-box rule, laid over those above. Empty: nothing is added';
  String get routeThrough => _ru ? 'Профиль' : 'Profile';
  String routeThroughName(String name) => _ru ? 'Через $name' : 'Through $name';
  String get rulePickExit => _ru ? 'Через какой профиль' : 'Through which profile';
  String get rulePickNone => _ru ? 'Профилей не найдено' : 'No profiles found';
  String get rulePickUnread => _ru ? 'Профили не прочитаны' : 'The profiles were not read';
  String get blockAds => _ru ? 'Блокировать рекламу' : 'Block ads';
  String get ruleSave => _ru ? 'Сохранить' : 'Save';
  String get ruleCancel => _ru ? 'Отмена' : 'Cancel';
  String get ruleNotSaved => _ru ? 'Правило не сохранено' : 'The rule was not saved';
  String get presetRussia => _ru ? 'Пресет «Россия»' : 'Preset: Russia';
  String get presetRussiaSub => _ru
      ? 'Заблокированное в России — через прокси, российские сервисы — напрямую (списки runetfreedom). Повторное добавление заменит правила пресета'
      : 'What is blocked in Russia through the proxy, Russian services directly (runetfreedom\'s lists). Adding it again replaces its rules';
  String get presetRussiaBlocked => _ru ? 'Заблокированное в России — через прокси' : 'Blocked in Russia: through the proxy';
  String get presetRussiaDirect => _ru ? 'Российские сервисы — напрямую' : 'Russian services: directly';
  String get ruleSetsTitle => _ru ? 'Наборы правил' : 'Rule-sets';
  String ruleSetsSub(int hours) => _ru
      ? 'Служба скачивает их сама и обновляет раз в $hours ч, пока ядро работает'
      : 'The service fetches them itself, and again every $hours h while the core runs';
  String get ruleSetsNone => _ru ? 'Правила не называют наборов' : 'No rule names a rule-set';
  String get ruleSetsUpdate => _ru ? 'Обновить' : 'Update';
  String get ruleSetsUpdating => _ru ? 'Обновление…' : 'Updating…';
  String get ruleSetsFailed => _ru ? 'Наборы не обновлены' : 'The rule-sets were not updated';
  // the service fetches a user's lists through that user's own running core alone (D-RULES-03)
  String get ruleSetsNoCore => _ru
      ? 'Наборы скачиваются через подключение: пока оно выключено, «Обновить» недоступно, а нужные наборы ждут подключения'
      : 'Rule-sets are fetched through the connection: while it is off, Update is not available and the lists wait for it';
  String get ruleSetsWaitNotice => _ru
      ? 'Нет подключения: наборы скачаются, когда вы подключитесь'
      : 'Not connected: the rule-sets are fetched once you connect';
  String get ruleSetsRunningNotice => _ru ? 'Обновление наборов уже идёт' : 'An update of the rule-sets is already running';
  String get ruleSetWaiting => _ru ? 'ждёт подключения' : 'waits for a connection';
  String get ruleSetPending => _ru ? 'новая версия применится при следующем подключении' : 'a newer version applies at the next connection';
  String get ruleSetNotYet => _ru ? 'ещё не скачан' : 'not fetched yet';
  String get ruleSetNotHttps => _ru ? 'не https: не скачивается' : 'not https: never fetched';
  String get ruleSetOff => _ru ? 'правило выключено' : 'its rule is off';
  String ruleSetFetched(String size, String when) => _ru ? '$size, скачан $when' : '$size, fetched $when';
  String ruleSetKinds(int kinds) => switch (kinds) {
        1 => _ru ? 'домены' : 'domains',
        2 => _ru ? 'адреса' : 'addresses',
        3 => _ru ? 'домены и адреса' : 'domains and addresses',
        _ => '',
      };

  String get today => _ru ? 'сегодня' : 'today';
  String get yesterday => _ru ? 'вчера' : 'yesterday';
  String get checkAddress => _ru ? 'Адрес' : 'Address';
  String get checkProtocol => _ru ? 'Протокол' : 'Protocol';
  String get checkButton => _ru ? 'Проверить' : 'Check';
  String get checkChecking => _ru ? 'Проверяю…' : 'Checking…';
  String get checkResult => _ru ? 'Результат' : 'Result';
  String get checkRuleFinal => _ru ? 'Остальное' : 'Everything else';
  String get checkAnswerProxy => _ru ? 'Через прокси' : 'Through the proxy';
  String checkAnswerProxyNotIn(String names) =>
      _ru ? 'Через прокси: не в «$names»' : 'Through the proxy: not in “$names”';
  String checkAnswerProxyRule(String name) => _ru ? 'Через прокси: «$name»' : 'Through the proxy: “$name”';
  String checkAnswerDirect(String name) => _ru ? 'Напрямую: «$name»' : 'Direct: “$name”';
  String checkAnswerBlock(String name) => _ru ? 'Блок: «$name»' : 'Block: “$name”';
  String checkRuleSetUpdated(String name, String when) => _ru ? '«$name» обновлён $when' : '“$name” updated $when';
  String checkRuleSetNotFetched(String name) => _ru ? '«$name» ещё не скачан' : '“$name” not fetched yet';
  String get checkNoRoute => _ru ? 'Маршрута нет' : 'No route';
  String get checkNeedsNiko => _ru ? 'Проверке маршрута нужна служба Niko' : 'Route check needs the Niko service';
  String get checkFailed => _ru ? 'Не удалось проверить' : 'Could not check';
  String get checkRecent => _ru ? 'Недавние' : 'Recent';
  String get checkClearRecent => _ru ? 'Очистить недавние' : 'Clear recent';
  String get checkSteps => _ru ? 'Шаги' : 'Steps';
  String shareOpen(String name) => _ru ? 'Поделиться «$name»' : 'Share “$name”';
  String shareTitle(String name) => _ru ? 'Поделиться «$name»' : 'Share “$name”';
  String get close => _ru ? 'Закрыть' : 'Close';
  String get shareShow => _ru ? 'Показать' : 'Show';
  String get shareHide => _ru ? 'Скрыть' : 'Hide';
  String get shareHidden => _ru ? 'Ссылка скрыта' : 'The link is hidden';
  String shareQrLabel(String name) => _ru ? 'QR-код ссылки на «$name»' : 'QR code of the link to “$name”';
  String get shareQrTooLong => _ru ? 'Ссылка слишком длинная для QR-кода: скопируйте её' : 'The link is too long for a QR code: copy it';
  String get shareCopyFailed => _ru ? 'Не скопировано' : 'Not copied';

  String get shareConfig => _ru ? 'Скопировать конфиг' : 'Copy the config';
  String get shareConfigSub => _ru
      ? 'Конфиг sing-box с вашими правилами и настройками. В нём пароли и ключи профиля.'
      : 'A sing-box config with your rules and settings. The profile\'s passwords and keys are in it.';
  String get shareConfigCopied => _ru ? 'Конфиг скопирован' : 'The config is copied';

  /// What the window says of an ExportConfig that failed, as [shareFailure].
  String shareConfigFailure(int? code) => switch (code) {
        StatusCode.failedPrecondition => _ru
            ? 'Конфиг дать нельзя: в нём был бы профиль узла raycontrol с ключами этого компьютера'
            : 'No config to give: a raycontrol node\'s profile with this computer\'s keys would be in it',
        StatusCode.invalidArgument || StatusCode.unimplemented =>
          _ru ? 'Из этого профиля конфиг не собрать' : 'No config can be built of this profile',
        _ => shareFailure(code),
      };

  /// What the window says of a ShareProfile that failed, by the code the daemon answered it with; its sentence stands
  /// under it.
  String shareFailure(int? code) => switch (code) {
        StatusCode.notFound => _ru ? 'Такого профиля уже нет' : 'There is no such profile any more',
        StatusCode.failedPrecondition =>
          _ru ? 'Ссылку на этот профиль дать нельзя' : 'There is no link to give for this profile',
        StatusCode.unimplemented =>
          _ru ? 'У профиля этого типа ссылки нет' : 'A profile of this type has no link',
        StatusCode.unavailable => _ru ? 'Служба не отвечает' : 'The service does not answer',
        StatusCode.deadlineExceeded => _ru ? 'Служба не ответила вовремя' : 'The service did not answer in time',
        _ => _ru ? 'Ссылку получить не удалось' : 'The link could not be had',
      };

  String get faqOpen => _ru ? 'Справка и частые вопросы' : 'Help and common questions';
  String get faqTitle => _ru ? 'Частые вопросы' : 'Common questions';
  String get faqSubtitle => _ru ? 'Коротко о том, что умеет окно' : 'A short guide to what the window does';
  String get back => _ru ? 'Назад' : 'Back';

  /// The questions and their answers; each says only what the window does now.
  List<(String, String)> get faqEntries => _ru
      ? const [
          (
            'Прокси или VPN?',
            'Режим выбирают в «Настройках» и на главной под статусом. В режиме «Прокси» ядро слушает местный порт '
                '(«Настройки → Вход для программ»), и программы подключаются к нему; при включённом «Системном прокси» '
                'система тоже направляется на него. В режиме VPN трафик берётся через виртуальный интерфейс. Режим, '
                'выбранный на главной, при работающем подключении профиля запускает его заново в новом режиме; выбранный '
                'в «Настройках» действует со следующего подключения.',
          ),
          (
            'Как добавить профиль?',
            'В «Узлах» нажмите «+» и вставьте ссылку: одну или несколько, по одной в строке. Ссылка подписки '
                'добавляет группу, профили приходят с её первым обновлением. Приглашение узла raycontrol '
                '(rcinv1, RCINV2, RCINV3) или пакет устройства (rcdev1) вставляются там же; если приглашению нужен PIN, '
                'окно спросит его: 6 цифр от администратора узла. Профиль можно и написать: «Новый профиль» у своей '
                'группы. «Изменить» (стрелка в строке профиля) открывает его поля: у частых типов форма, у остальных '
                'JSON. Обновление подписки перезапишет правку её профиля; профили узла raycontrol не меняются.',
          ),
          (
            'Как поделиться профилем?',
            'В «Узлах» нажмите «Поделиться» в строке профиля: окно покажет ссылку и её QR-код. В ссылке ключи '
                'профиля, поэтому она скрыта, пока вы не нажмёте «Показать»; отдавайте её только тем, кому доверяете. '
                'У профилей узла raycontrol такого значка нет: другому устройству нужно своё приглашение.',
          ),
          (
            'Куда пойдёт адрес?',
            '«Проверка маршрута» берёт адрес и говорит, какое правило его заберёт и пойдёт ли он через прокси, '
                'напрямую или будет заблокирован. Правила видны в виде «Расширенный». '
                'А как ядро ведёт себя на деле, видно в «Журнале»; рядом с ним Ping, Трассировка и проверка NAT.',
          ),
          (
            'Пускать из локальной сети',
            'Переключатель в «Настройки → Вход для программ» открывает порт местного прокси для других устройств. '
                'Порт всегда закрыт логином: если пароля нет, окно делает его само и показывает, пока он новый; '
                'нажатие строки копирует значение.',
          ),
          (
            'Журнал и отчёты о сбоях',
            'В «Журнале» строки ядра можно выделить, скопировать целиком или сохранить в файл («Загрузки»). Если ядро '
                'упало, над журналом появляется отчёт с действием «Экспорт»: в архиве журнал ядра, без его конфига.',
          ),
        ]
      : const [
          (
            'Proxy or VPN?',
            'The mode is chosen in Settings and on the main screen under the status. In Proxy mode the core listens on '
                'a local port (Settings → Inbound) and programs connect to it; with “System proxy” on, the system is '
                'pointed at it too. In VPN mode the traffic is taken through a virtual interface. A mode '
                'chosen on the main screen restarts a running profile connection in the new mode; one chosen in Settings '
                'applies at the next connection.',
          ),
          (
            'How do I add a profile?',
            'In Nodes press “+” and paste a link: one, or several, one a line. A subscription\'s link adds a group, '
                'its profiles come with its first update. A raycontrol node\'s invite (rcinv1, RCINV2, RCINV3) or a '
                'device package (rcdev1) goes in the same place; if the invite needs a PIN the window asks for it: '
                '6 digits from the node\'s administrator. A profile can be written by hand too: “New profile” by a '
                'group of your own. “Edit” (the arrow in a profile\'s row) opens its fields: a form for the common '
                'types, JSON for the rest. A subscription\'s update overwrites an edit of its profiles; a raycontrol '
                'node\'s profiles are not edited.',
          ),
          (
            'How do I share a profile?',
            'In Nodes press “Share” in the profile\'s row: the window shows its link and a QR code of it. The link '
                'carries the profile\'s keys, so it is hidden until you press “Show”; give it only to those you trust. '
                'A raycontrol node\'s profiles have no such button: another device takes an invite of its own.',
          ),
          (
            'Where does an address go?',
            '“Route check” takes an address and says which rule takes it and whether it goes through the proxy, '
                'direct or is blocked. The rules show in the Advanced view. What the core does in '
                'fact is in the Log; beside it are Ping, Trace and the NAT check.',
          ),
          (
            'Let the LAN in',
            'The switch in Settings → Inbound opens the local proxy\'s port to other devices. The port always asks '
                'for a login: with no password set the window makes one and shows it while it is new; pressing the '
                'row copies the value.',
          ),
          (
            'The log and crash reports',
            'In the Log the core\'s lines can be selected, copied whole or saved to a file (Downloads). If the core '
                'crashed, a report shows over the log with the action “Export”: the archive has the core\'s log and not its '
                'config.',
          ),
        ];

  String get checkNotes => _ru ? 'Заметки ядра' : 'Core notes';

  // the nodes' rules (rules-v1): the Android app's words
  static String _ruCount(int n, String one, String few, String many) {
    final tens = n % 100, ones = n % 10;
    if (ones == 1 && tens != 11) return '$n $one';
    if (ones >= 2 && ones <= 4 && (tens < 12 || tens > 14)) return '$n $few';
    return '$n $many';
  }
  String get nodeRules => _ru ? 'Правила узла' : 'Node rules';
  String get nodeRulesLocked => _ru ? 'Задано подпиской' : 'Set by the subscription';
  String get nodeRulesNote => _ru
      ? 'Стоят выше ваших правил. На этом компьютере их не изменить: их задаёт администратор узла.'
      : 'They stand above your rules. They cannot be changed on this computer: the node\'s administrator sets them.';
  String get nodeRulesLists => _ru ? 'Списки' : 'Lists';
  String nodeRulesListsSub(String a, String b, String c) => _ru
      ? 'версия %1\$s · %2\$s · %3\$s'
      : 'version %1\$s · %2\$s · %3\$s';
  String get nodeRulesListsNone => _ru ? 'списков ещё нет' : 'no lists yet';
  String get nodeRulesSourceNode => _ru ? 'от узла' : 'from the node';
  String get nodeRulesSourceGithub => _ru ? 'с GitHub' : 'from GitHub';
  String get nodeRulesSourceSnapshot => _ru ? 'встроенные' : 'built in';
  String nodeRulesFreshUntil(String a) => _ru ? 'подтверждены до $a' : 'confirmed until $a';
  String get nodeRulesFreshUnconfirmed => _ru ? 'не подтверждены' : 'not confirmed';
  String get nodeRulesFreshExpired => _ru ? 'устарели' : 'out of date';
  String get nodeRuleDoBlock => _ru ? 'Блок' : 'Block';
  String get nodeRuleDoNode => _ru ? 'Через узел' : 'Through the node';
  String nodeRuleDoRelay(String a) => _ru ? 'Ретранслятор · $a' : 'Relay · $a';
  String get nodeRuleDoRelayUnknown => _ru ? 'Ретранслятор' : 'Relay';
  String get nodeRuleDoDirect => _ru ? 'Напрямую' : 'Direct';
  String get nodeRuleDoDropped => _ru ? 'Отброшено' : 'Dropped';
  String get nodeRuleStateOk => _ru ? 'Действует' : 'In force';
  String get nodeRuleStateWaiting => _ru ? 'Ждёт файлы' : 'Waiting for files';
  String get nodeRuleStateDirectWaits => _ru ? 'Ждёт правила выше' : 'Waiting for the rules above';
  String get nodeRuleStateNotFound => _ru ? 'Нет в списках: не применяется' : 'Not in the lists: not applied';
  String get nodeRuleStateDropped => _ru ? 'Не применяется' : 'Not applied';
  String get nodeRuleStateCdn => _ru
      ? 'Не применяется: набор для проверки ретрансляторов'
      : 'Not applied: a set for checking relays';
  String get nodeRuleStateRelayNotInsideOnly => _ru
      ? 'Не применяется: через ретранслятор идут только наборы, доступные изнутри страны'
      : 'Not applied: only sets reachable from inside a country go through a relay';
  String get nodeRuleStateRelayOwn => _ru
      ? 'Не применяется: набор узла через ретранслятор не идёт'
      : 'Not applied: the node\'s own set cannot go through a relay';
  String get nodeRuleStateRelayOtherCountry => _ru
      ? 'Не применяется: ретранслятор в другой стране'
      : 'Not applied: the relay is in another country';
  String get nodeRuleStateOwnTag => _ru
      ? 'Не применяется: набор узла назван неверно'
      : 'Not applied: the node\'s set is misnamed';
  String get nodeRuleStateUnknownAction => _ru
      ? 'Не применяется: действие, которого эта версия не знает'
      : 'Not applied: an action this version does not know';
  String get nodeRuleOwnHolds => _ru ? 'В наборе' : 'Holds';
  String get nodeRuleOwnEmpty => _ru ? 'Ничего' : 'Nothing';
  String nodeRuleOwnNames(int n) => _ru
      ? _ruCount(n, 'имя', 'имени', 'имён')
      : '$n ${n == 1 ? 'name' : 'names'}';
  String nodeRuleOwnSubnets(int n) => _ru
      ? _ruCount(n, 'подсеть', 'подсети', 'подсетей')
      : '$n ${n == 1 ? 'subnet' : 'subnets'}';
  String nodeRuleOwnSub(String a) => _ru ? 'Набор узла · $a' : 'Node\'s set · $a';
  String get nodeRuleTitleAds => _ru ? 'Реклама и трекеры' : 'Ads and trackers';
  String nodeRuleTitleAdsIn(String a) => _ru ? 'Реклама и трекеры ($a)' : 'Ads and trackers ($a)';
  String nodeRuleTitleBlocked(String a) => _ru ? 'Заблокированное ($a)' : 'Blocked ($a)';
  String nodeRuleTitleInsideOnly(String a) => _ru
      ? 'Доступное только изнутри ($a)'
      : 'Reachable only from inside ($a)';
  String nodeRuleTitleCountry(String a) => _ru ? 'Все адреса ($a)' : 'All addresses ($a)';
  String nodeRuleTitleCdn(String a) => _ru ? 'Адреса CDN: $a' : 'CDN addresses: $a';
  String get nodeRulePath => _ru ? 'Путь' : 'Path';
  String get nodeRuleStateTitle => _ru ? 'Состояние' : 'State';
  String get nodeRuleSetTitle => _ru ? 'Набор' : 'Set';
  String get nodeRuleNoteWaiting => _ru
      ? 'Начнёт действовать, когда скачается файл набора: Niko скачает его сам при подключении.'
      : 'It takes effect once the set\'s file is downloaded: Niko downloads it by itself while connected.';
  String get nodeRuleNoteDirectWaits => _ru
      ? 'Начнёт действовать, когда скачаются наборы правил выше: без них то, что эти правила держат в туннеле, ушло бы мимо.'
      : 'It takes effect once the sets of the rules above it are downloaded: without them, what those rules keep in the tunnel would go around it.';
  String get nodeRuleNoteNotFound => _ru
      ? 'В списках на этом компьютере такого набора нет: обновите узел или напишите его администратору.'
      : 'This computer\'s lists have no such set: update the node, or write to its administrator.';
  String get nodeRuleNoteDropped => _ru ? 'Напишите администратору узла.' : 'Write to the node\'s administrator.';
  String get nodeRuleRelayAsked => _ru ? 'Узел просит' : 'The node asks for';
  String get nodeRuleFallback => _ru ? 'Если ретранслятор недоступен' : 'If the relay is unavailable';
  String get nodeRuleNoteRelay => _ru
      ? 'Через ретранслятор идёт то, что есть в наборе. Если он куда-то не пускает, правило делает то, что задано на случай, когда ретранслятор недоступен.'
      : 'What is in the set goes to the relay. Where the relay does not let it through, the rule does what it is set to do when the relay is unavailable.';
  String get nodeRuleNoteRelaySees => _ru
      ? 'Ретранслятор в этой стране видит, куда идёт этот трафик.'
      : 'The relay in this country sees where this traffic goes.';
  String get nodeRuleNoteRelayProof => _ru
      ? 'Ретранслятор пускает только подтверждённые телефоны. На компьютере правило делает то, что задано на случай, когда ретранслятор недоступен.'
      : 'The relay lets in only proven phones. On a computer the rule does what it is set to do when the relay is unavailable.';
  String get nodeRuleNoteRelayNone => _ru
      ? 'С этого компьютера ретранслятор для правил не используется, поэтому правило делает то, что задано на случай, когда он недоступен.'
      : 'This computer cannot use the relay for rules, so the rule does what it is set to do when the relay is unavailable.';
  String get nodeRuleNoteRelayLater => _ru
      ? 'Служба Niko на этом компьютере старше окна и ретрансляторы для правил не использует. Обновите Niko. До этого правило делает то, что задано на случай, когда ретранслятор недоступен.'
      : 'The Niko service on this computer is older than the window and does not use relays for rules. Update Niko. Until then the rule does what it is set to do when the relay is unavailable.';
  String get nodeRuleNoteDirect => _ru
      ? 'Эти сервисы видят ваш настоящий адрес, а не адрес узла.'
      : 'These services see your real address, not the node\'s.';
  String nodeRulesNew(String a) => _ru ? '$a: новые правила' : '$a: new rules';
  String nodeRulesNewDirect(String a) => _ru
      ? '$a отправляет часть трафика напрямую'
      : '$a sends some traffic direct';
  String get nodeRulesNewText => _ru
      ? 'Эти правила задал администратор узла, и они уже действуют. Правило «Напрямую» показывает этим сервисам ваш настоящий адрес, а не адрес узла.'
      : 'The node\'s administrator set these rules, and they are in force now. A direct rule shows those services your real address, not the node\'s.';
  String get nodeRulesAttention => _ru ? 'Требует внимания' : 'Needs attention';
  String get nodeRulesAttentionNote => _ru
      ? 'Списки при этом работают, выключать ничего не нужно.'
      : 'The lists keep working: nothing needs turning off.';
  String nodeRulesAlarmOld(String a) => _ru ? 'Узел $a отдаёт старые списки' : 'Node $a serves old lists';
  String get nodeRulesAlarmOldSub => _ru
      ? 'На GitHub уже новее. Обновите узел, а если не поможет, напишите его администратору.'
      : 'GitHub has newer ones. Update the node, and if that does not help, write to its administrator.';
  String get nodeRulesAlarmVerify => _ru ? 'Не удалось проверить списки' : 'The lists could not be checked';
  String get nodeRulesAlarmVerifySub => _ru
      ? 'Проверки на GitHub не проходят. Проверьте подключение и нажмите «Проверить сейчас».'
      : 'The checks on GitHub fail. Check the connection and press “Check now”.';
  String get nodeRulesAlarmCi => _ru ? 'Выпуск списков не завершён' : 'The lists\' release is not finished';
  String get nodeRulesAlarmCiSub => _ru
      ? 'Новый выпуск ещё не подтверждён. Делать ничего не нужно: Niko проверит снова сам.'
      : 'A newer release is not confirmed yet. Nothing to do: Niko checks again by itself.';
  String get nodeRulesAlarmExpired => _ru ? 'Списки устарели' : 'The lists are out of date';
  String get nodeRulesAlarmExpiredSub => _ru
      ? 'Срок их подтверждения истёк. Подключитесь: Niko проверит их через подключение.'
      : 'Their confirmation has expired. Connect: Niko checks them through the connection.';
  String get nodeRulesAlarmSnapshot => _ru ? 'Работают встроенные списки' : 'The built-in lists are in use';
  String get nodeRulesAlarmSnapshotSub => _ru
      ? 'Niko возьмёт проверенные списки с узла или GitHub, как только сможет.'
      : 'Niko takes checked lists from the node or GitHub as soon as it can.';
  String get nodeRulesAlarmManifest => _ru ? 'Версия списков отклонена' : 'A version of the lists was refused';
  String get nodeRulesAlarmManifestSub => _ru
      ? 'Её подпись не сошлась. Остаются прежние списки.'
      : 'Its signature did not verify. The lists in use stay.';
  String get nodeRulesAlarmFile => _ru ? 'Файл списков отклонён' : 'A file of the lists was refused';
  String get nodeRulesAlarmFileSub => _ru
      ? 'Он не совпал с подписанными списками. Остаётся прежний файл.'
      : 'It is not the one the signed lists name. The former file stays.';
  String get nodeRulesVersion => _ru ? 'Версия' : 'Version';
  String nodeRulesVersionBuilt(String a) => _ru ? 'собрана $a' : 'built $a';
  String get nodeRulesVersionNone => _ru ? 'ещё нет' : 'none yet';
  String get nodeRulesSource => _ru ? 'Откуда' : 'Source';
  String get nodeRulesFreshness => _ru ? 'Свежесть' : 'Freshness';
  String nodeRulesFreshUntilValue(String a) => _ru ? 'до $a' : 'until $a';
  String get nodeRulesFreshConfirmed => _ru ? 'подтверждена' : 'confirmed';
  String get nodeRulesFreshSinceRestart => _ru
      ? 'не проверялась после перезагрузки'
      : 'not checked since the restart';
  String get nodeRulesGithub => _ru ? 'Проверка на GitHub' : 'Check on GitHub';
  String get nodeRulesLastOk => _ru ? 'Последняя удачная' : 'Last good';
  String get nodeRulesLastTry => _ru ? 'Последняя попытка' : 'Last try';
  String get nodeRulesFailures => _ru ? 'Неудач подряд' : 'Failures in a row';
  String get nodeRulesNever => _ru ? 'никогда' : 'never';
  String get nodeRulesCheckNow => _ru ? 'Проверить сейчас' : 'Check now';
  String get nodeRulesChecking => _ru ? 'Проверяю…' : 'Checking…';
  String get nodeRulesCheckOffline => _ru
      ? 'Проверка идёт через подключение: сначала подключитесь.'
      : 'The check goes through the connection: connect first.';
  String get nodeRulesFromNode => _ru ? 'От узла' : 'From the node';
  String nodeRulesNodeTitle(String a) => _ru ? 'Правила узла $a' : 'Rules of $a';
  String nodeRulesNodeSub(int n) => _ru
      ? _ruCount(n, 'правило · выше ваших', 'правила · выше ваших', 'правил · выше ваших')
      : '$n ${n == 1 ? 'rule · above yours' : 'rules · above yours'}';
  String nodeRulesNodeNotApplied(int n) => _ru
      ? _ruCount(n, 'не применяется', 'не применяются', 'не применяются')
      : '$n ${n == 1 ? 'not applied' : 'not applied'}';
  /// A number written with a point, with the language's own mark.
  String decimal(String number) => _ru ? number.replaceFirst('.', ',') : number;
  String get nodeRulesRead => _ru ? 'Понятно' : 'Got it';
  String get nodeRulesRestart => _ru
      ? 'Подключение работает со старыми правилами: переподключитесь, чтобы действовали эти'
      : 'The connection runs with the former rules: reconnect to put these in force';

  /// A country the lists name, by its code: the ones they have today; another one is shown by its code.
  String country(String code) => switch (code.toLowerCase()) {
        'ru' => _ru ? 'Россия' : 'Russia',
        'by' => _ru ? 'Беларусь' : 'Belarus',
        'kz' => _ru ? 'Казахстан' : 'Kazakhstan',
        'ua' => _ru ? 'Украина' : 'Ukraine',
        'ir' => _ru ? 'Иран' : 'Iran',
        'cn' => _ru ? 'Китай' : 'China',
        'tr' => _ru ? 'Турция' : 'Türkiye',
        _ => code.toUpperCase(),
      };
}
