import 'package:niko_desktop/screens/profile_editor.dart';

/// What a field of the editor's form takes: text, a number (digits), a switch turned on, one of a choice's values.
enum FillInput { text, number, flag, choice }

/// A field of the form filled as a user would: its bean key, what is typed or chosen (a choice's [label] is its
/// segment's), what the bean then holds ([written]).
class Fill {
  const Fill.text(this.key, String this.value) : input = FillInput.text, label = '';
  const Fill.number(this.key, String this.value) : input = FillInput.number, label = '';
  const Fill.flag(this.key) : input = FillInput.flag, value = true, label = '';
  const Fill.choice(this.key, this.value, this.label) : input = FillInput.choice;

  final FillInput input;
  final String key;
  final Object value;
  final String label;

  Object get written => input == FillInput.number ? int.parse(value as String) : value;

  /// Applies it as the form does, through the bean's own setters.
  void applyTo(ProfileBean bean) => switch (input) {
    FillInput.text => bean.setText(key, value as String),
    FillInput.number => bean.setNumber(key, value as String),
    // Trojan-Go's layer of Shadowsocks is no flag of its bean
    FillInput.flag => key == 'encryption' ? bean.setShadowsocks(true) : bean.setFlag(key, true),
    FillInput.choice => bean.choose(key, value),
  };
}

// readable values only (the repository's "Secrets" check): documentation addresses, a UUID of zeros, base64 keys of
// one letter
const _uuid = '00000000-0000-0000-0000-000000000001';
const _key = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';
const _password = 'test-password';

List<Fill> _top(String name, String server, String port) => [
  Fill.text('name', name),
  Fill.text('serverAddress', server),
  Fill.number('serverPort', port),
];

List<Fill> _tls({bool fingerprint = true, bool reality = false}) => [
  const Fill.text('sni', 'example.com'),
  const Fill.text('alpn', 'h2'),
  if (fingerprint) const Fill.text('utlsFingerprint', 'chrome'),
  if (reality) ...[const Fill.text('realityPubKey', _key), const Fill.text('realityShortId', '0123')],
  const Fill.flag('allowInsecure'),
];

/// The kinds with a form of fields: a chain has a list of profiles instead.
final filledKinds = ProfileKind.all.where((kind) => kind.form && kind.type != 'chain');

/// Every field of the form of each of [filledKinds], by the kind's label, in the order the form shows them: a choice
/// before the fields it opens. The editor's widget test fills the form with these and checks that the form has no
/// field more; the test against the real daemon fills a bean with them and saves it.
final formFills = <String, List<Fill>>{
  'VLESS': [
    ..._top('VLESS test', '192.0.2.1', '443'),
    const Fill.text('uuid', _uuid),
    const Fill.text('vlessEncryption', 'none'),
    const Fill.choice('encryption', 'xtls-rprx-vision', 'xtls-rprx-vision'),
    const Fill.text('type', 'ws'),
    const Fill.text('host', 'example.com'),
    const Fill.text('path', '/ws'),
    const Fill.choice('security', 'tls', 'TLS'),
    ..._tls(reality: true),
  ],
  'VMess': [
    ..._top('VMess test', '192.0.2.2', '443'),
    const Fill.text('uuid', _uuid),
    const Fill.text('encryption', 'auto'),
    const Fill.text('type', 'grpc'),
    const Fill.text('path', 'test-service'),
    const Fill.choice('security', 'tls', 'TLS'),
    ..._tls(reality: true),
  ],
  'Trojan': [
    ..._top('Trojan test', '192.0.2.3', '443'),
    const Fill.text('password', _password),
    const Fill.text('type', 'tcp'),
    const Fill.choice('security', 'tls', 'TLS'),
    ..._tls(reality: true),
  ],
  'HTTP': [
    ..._top('HTTP test', '192.0.2.4', '8080'),
    const Fill.text('username', 'user'),
    const Fill.text('password', _password),
    const Fill.choice('security', 'tls', 'TLS'),
    ..._tls(reality: true),
  ],
  'Shadowsocks': [
    ..._top('Shadowsocks test', '192.0.2.5', '8388'),
    const Fill.text('method', 'aes-256-gcm'),
    const Fill.text('password', _password),
    const Fill.flag('sUoT'),
  ],
  'SOCKS': [
    ..._top('SOCKS test', '192.0.2.6', '1080'),
    const Fill.choice('protocol', 2, 'SOCKS5'),
    const Fill.text('username', 'user'),
    const Fill.text('password', _password),
    const Fill.flag('sUoT'),
  ],
  'Hysteria2': [
    const Fill.text('name', 'Hysteria2 test'),
    const Fill.text('serverAddress', '192.0.2.7'),
    const Fill.text('serverPorts', '443,5000-6000'),
    const Fill.text('authPayload', _password),
    const Fill.text('obfuscation', 'test-obfs'),
    const Fill.text('sni', 'example.com'),
    const Fill.flag('allowInsecure'),
    const Fill.number('uploadMbps', '50'),
    const Fill.number('downloadMbps', '100'),
    const Fill.number('hopInterval', '30'),
  ],
  'TUIC': [
    ..._top('TUIC test', '192.0.2.8', '443'),
    const Fill.text('uuid', _uuid),
    const Fill.text('token', _password),
    const Fill.choice('udpRelayMode', 'quic', 'quic'),
    const Fill.choice('congestionController', 'cubic', 'cubic'),
    const Fill.text('sni', 'example.com'),
    const Fill.text('alpn', 'h3'),
    const Fill.flag('allowInsecure'),
  ],
  'WireGuard': [
    ..._top('WireGuard test', '192.0.2.9', '51820'),
    const Fill.text('localAddress', '10.0.0.2/32'),
    const Fill.text('privateKey', _key),
    const Fill.text('peerPublicKey', _key),
    const Fill.text('peerPreSharedKey', _key),
    const Fill.number('mtu', '1420'),
  ],
  'naive': [
    ..._top('naive test', '192.0.2.10', '443'),
    const Fill.text('username', 'user'),
    const Fill.text('password', _password),
    const Fill.choice('proto', 'quic', 'QUIC'),
    const Fill.text('sni', 'example.com'),
  ],
  'Trojan-Go': [
    ..._top('Trojan-Go test', '192.0.2.12', '443'),
    const Fill.text('password', _password),
    const Fill.flag('mux'),
    const Fill.text('sni', 'example.com'),
    const Fill.flag('allowInsecure'),
    const Fill.choice('type', 'ws', 'WebSocket'),
    const Fill.text('host', 'example.com'),
    const Fill.text('path', '/ws'),
    const Fill.flag('encryption'),
    const Fill.text(ProfileBean.ssMethod, 'AES-256-GCM'),
    const Fill.text(ProfileBean.ssPassword, 'test:password'),
  ],
  'Mieru': [
    ..._top('Mieru test', '192.0.2.13', '2999'),
    const Fill.text('username', 'user'),
    const Fill.text('password', _password),
    const Fill.choice('protocol', 'UDP', 'UDP'),
    const Fill.number('mtu', '1380'),
    const Fill.choice('multiplexing', 'high', 'высокое'),
    const Fill.choice('handshakeMode', 'no_wait', 'без ожидания'),
    const Fill.text('trafficPattern', 'AAAA'),
  ],
  'SSH': [
    ..._top('SSH test', '192.0.2.14', '22'),
    const Fill.text('username', 'user'),
    const Fill.choice('authType', 2, 'Ключ'),
    const Fill.text('privateKey', _key),
    const Fill.text('privateKeyPassphrase', _password),
    const Fill.text('publicKey', 'ssh-ed25519 $_key'),
  ],
  'ShadowTLS': [
    ..._top('ShadowTLS test', '192.0.2.15', '443'),
    const Fill.text('password', _password),
    const Fill.choice('version', 2, '2'),
    ..._tls(),
  ],
  'AnyTLS': [..._top('AnyTLS test', '192.0.2.11', '443'), const Fill.text('password', _password), ..._tls()],
};

/// A new profile's bean of [kind], filled from [formFills] through the editor's own setters.
ProfileBean filledBean(ProfileKind kind) {
  final bean = ProfileBean.of(kind);
  for (final fill in formFills[kind.label]!) {
    fill.applyTo(bean);
  }
  return bean;
}
