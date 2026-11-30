import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'fake_daemon_server.dart';

/// One HTTP/2 frame: the 9 bytes of its header, then [payload].
List<int> frame(int type, int flags, int stream, List<int> payload) => [
      ...(ByteData(4)..setUint32(0, payload.length)).buffer.asUint8List().sublist(1),
      type,
      flags,
      ...(ByteData(4)..setUint32(0, stream)).buffer.asUint8List(),
      ...payload,
    ];

/// A header as HPACK's literal without indexing, with a new name and no Huffman: every string here is under 127.
List<int> literal(String name, String value) => [
      0,
      name.length,
      ...ascii.encode(name),
      value.length,
      ...ascii.encode(value),
    ];

void main() {
  test('a connection given up while a call\'s frames are on their way: the package\'s error put down', () async {
    final server = FakeDaemonServer();
    await server.serve();
    final socket = await Socket.connect('127.0.0.1', server.port);
    socket.listen((_) {}, onError: (Object _) {});
    // As the window's channel does when it lets go of a link in the middle of a call, in one write, so the server
    // reads it all at once: a unary call, its request and the client's GOAWAY behind them. The server closes the
    // connection's own sink at the GOAWAY; package:grpc then adds to it for the call's frames still queued.
    socket.add([
      ...ascii.encode('PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n'),
      ...frame(0x4, 0, 0, []), // SETTINGS
      ...frame(0x1, 0x4, 1, [
        // HEADERS, END_HEADERS
        ...literal(':method', 'POST'),
        ...literal(':scheme', 'http'),
        ...literal(':path', '/desktop.DesktopService/GetDaemonInfo'),
        ...literal(':authority', '127.0.0.1'),
        ...literal('content-type', 'application/grpc'),
        ...literal('te', 'trailers'),
      ]),
      ...frame(0x0, 0x1, 1, [0, 0, 0, 0, 0]), // DATA, END_STREAM: an Empty, uncompressed
      ...frame(0x7, 0, 0, [0, 0, 0, 0, 0, 0, 0, 0]), // GOAWAY: no stream of the server's, NO_ERROR
    ]);
    await socket.flush();
    // the error came and was put down: without the server's zone it fails this test
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (server.lateData == 0) {
      if (DateTime.now().isAfter(deadline)) fail('the late frame never reached the server');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(server.lateData, 1);
    socket.destroy();
    await server.shutdown();
  });
}
