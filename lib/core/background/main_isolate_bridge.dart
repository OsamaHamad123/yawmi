import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Lets a background isolate (workmanager job, notification action) hand
/// work to the app's main isolate when the app is running.
///
/// Why: Hive is single-writer. If the UI isolate has the boxes open and a
/// background isolate writes the same files, the append-only logs can get
/// interleaved and the UI keeps a stale in-memory copy. So background code
/// first tries [send]; only when nobody answers (app not running) does it
/// open Hive itself.
///
/// Messages must be isolate-group-safe: maps/lists of strings, numbers, bools.
abstract final class MainIsolateBridge {
  static const _portName = 'daab.main_isolate';
  static ReceivePort? _port;

  /// Main isolate: start answering. [handler] returns true when it handled
  /// the message. Calling it again replaces the previous handler.
  static void listen(Future<bool> Function(Map<String, Object?> message) handler) {
    _port?.close();
    IsolateNameServer.removePortNameMapping(_portName);
    final port = ReceivePort();
    IsolateNameServer.registerPortWithName(port.sendPort, _portName);
    _port = port;
    port.listen((raw) async {
      if (raw is! List || raw.length != 2) return;
      final message = raw[0];
      final reply = raw[1];
      if (message is! Map || reply is! SendPort) return;
      var ok = false;
      try {
        ok = await handler(Map<String, Object?>.from(message));
      } catch (e) {
        debugPrint('MainIsolateBridge: handler failed: $e');
      }
      reply.send(ok);
    });
  }

  /// Background isolate: true if the main isolate handled [message].
  /// False when the app isn't running (no port, or a stale port from a dead
  /// isolate that never answers within [timeout]).
  static Future<bool> send(
    Map<String, Object?> message, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final main = IsolateNameServer.lookupPortByName(_portName);
    if (main == null) return false;
    final reply = ReceivePort();
    try {
      main.send([message, reply.sendPort]);
      final answer = await reply.first.timeout(timeout);
      return answer == true;
    } on TimeoutException {
      return false;
    } finally {
      reply.close();
    }
  }
}
