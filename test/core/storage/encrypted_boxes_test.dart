import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/storage/cipher_key_store.dart';
import 'package:yawmi/core/storage/encrypted_boxes.dart';
import 'package:yawmi/core/storage/local_store.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_enc_test');
  });

  tearDown(() async {
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  bool exists(String box) =>
      File('${dir.path}${Platform.pathSeparator}$box.hive').existsSync();

  /// An old (v2.0) install: plain boxes written by the unencrypted store.
  Future<void> seedPlainInstall() async {
    final old = LocalStore();
    await old.initForTest(dir.path);
    await old.put('days', '2026-12-05', {'fajr': true, 'quran_pages': 4});
    await old.put('sync_queue', 'op_000000000001', {
      'table': 'days',
      'action': 'upsert',
      'seq': 1,
      'uid': 'u1',
    });
    await old.put('sync_dead_letters', 'op_000000000000', {
      'table': 'expenses',
      'seq': 0,
    });
    await old.put('meta', 'sync_seq', {'v': 1});
    await Hive.close();
  }

  Future<LocalStore> openEncrypted(CipherKeyStore keys) async {
    final store = LocalStore();
    await store.initEncryptedForTest(dir.path, keys);
    return store;
  }

  test('migrates plain boxes: pending ops and dead letters survive, plain files go', () async {
    await seedPlainInstall();
    final keys = MemoryCipherKeyStore();

    final store = await openEncrypted(keys);

    expect(keys.key, hasLength(32));
    expect(store.get('days', '2026-12-05'), {'fajr': true, 'quran_pages': 4});
    expect(store.keys('sync_queue'), ['op_000000000001']);
    expect(store.get('sync_queue', 'op_000000000001')!['uid'], 'u1');
    expect(store.keys('sync_dead_letters'), ['op_000000000000']);
    expect(store.get('meta', 'sync_seq'), {'v': 1});
    expect(exists('days'), isFalse);
    expect(exists('sync_queue'), isFalse);
    expect(exists('days_enc'), isTrue);
    expect(exists('days_tmp'), isFalse);
  });

  test('the encrypted file does not contain the plain text', () async {
    final store = await openEncrypted(MemoryCipherKeyStore());
    await store.put('expenses', 'e1', {'note': 'SECRET-NOTE-123'});
    await Hive.close();

    final bytes = File('${dir.path}${Platform.pathSeparator}expenses_enc.hive')
        .readAsBytesSync();
    expect(String.fromCharCodes(bytes).contains('SECRET-NOTE-123'), isFalse);
  });

  test('second start reuses the key and reads the data back', () async {
    final keys = MemoryCipherKeyStore();
    final first = await openEncrypted(keys);
    await first.put('settings', 'k', {'v': 7});
    final key = List<int>.of(keys.key!);
    await Hive.close();

    final second = await openEncrypted(keys);
    expect(keys.key, key);
    expect(second.getInt('k'), 7);
  });

  test(
    'crash while copying (plain + tmp): tmp is dropped and the copy redone',
    () async {
      await seedPlainInstall();
      final keys = MemoryCipherKeyStore(Hive.generateSecureKey());
      // A half-written tmp from the crashed run, with a stale value.
      Hive.init(dir.path);
      final tmp = await Hive.openBox<String>(
        'days_tmp',
        encryptionCipher: HiveAesCipher(keys.key!),
      );
      await tmp.put('2026-12-05', '{"fajr":false}');
      await Hive.close();

      final store = await openEncrypted(keys);
      expect(store.get('days', '2026-12-05'), {'fajr': true, 'quran_pages': 4});
      expect(exists('days_tmp'), isFalse);
      expect(exists('days'), isFalse);
    },
  );

  test(
    'crash after the rename (plain + enc): the encrypted copy wins',
    () async {
      final keys = MemoryCipherKeyStore();
      final store = await openEncrypted(keys);
      await store.put('sync_queue', 'op_1', {'seq': 1, 'v': 'encrypted'});
      await Hive.close();
      // The plain file that the crashed run did not get to delete.
      Hive.init(dir.path);
      final plain = await Hive.openBox<String>('sync_queue');
      await plain.put('op_1', '{"seq":1,"v":"plain"}');
      await Hive.close();

      final again = await openEncrypted(keys);
      expect(again.get('sync_queue', 'op_1')!['v'], 'encrypted');
      expect(exists('sync_queue'), isFalse);
    },
  );

  test(
    'lost key: unreadable encrypted boxes are deleted, the app starts empty',
    () async {
      final first = await openEncrypted(MemoryCipherKeyStore());
      await first.put('days', 'd', {'x': 1});
      await Hive.close();

      final store = await openEncrypted(
        MemoryCipherKeyStore(),
      ); // keystore wiped
      expect(store.keys('days'), isEmpty);
      await store.put('days', 'd', {'x': 2});
      expect(store.get('days', 'd'), {'x': 2});
    },
  );

  test('a keystore that does not persist the key fails loudly', () async {
    await expectLater(
      EncryptedBoxes.open(
        dir: dir.path,
        names: const ['days'],
        keys: _ForgetfulKeys(),
      ),
      throwsStateError,
    );
  });

  test(
    'sign-out wipe still works on encrypted boxes and keeps the sync boxes',
    () async {
      final store = await openEncrypted(MemoryCipherKeyStore());
      await store.put('days', 'd', {'x': 1});
      await store.put('sync_queue', 'op_1', {'seq': 1});
      await store.clearAll(keep: LocalStore.syncBoxes);
      expect(store.keys('days'), isEmpty);
      expect(store.keys('sync_queue'), ['op_1']);
    },
  );
}

class _ForgetfulKeys implements CipherKeyStore {
  @override
  Future<List<int>?> read() async => null;

  @override
  Future<void> write(List<int> key) async {}
}
