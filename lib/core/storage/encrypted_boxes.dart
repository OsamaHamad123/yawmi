import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';

import 'cipher_key_store.dart';

/// Opens LocalStore's boxes encrypted (AES-256, `HiveAesCipher`) and
/// migrates the plain boxes of older installs on the way.
///
/// File layout: the encrypted copy of box `days` is the Hive box
/// `days_enc` (`days_enc.hive`); the old plain one was `days`. Encoding the
/// state in the FILE NAME (not in a separate marker) is what makes the
/// migration crash-safe: renaming a file is atomic, so at any moment the
/// disk is in one of these states, each with one obvious next step:
///
/// | on disk            | meaning                         | next step              |
/// |--------------------|---------------------------------|------------------------|
/// | `x` only           | old install, not migrated       | migrate                |
/// | `x` + `x_tmp`      | crashed while copying           | drop tmp, migrate      |
/// | `x` + `x_enc`      | crashed after the copy was done | drop the plain file    |
/// | `x_enc` only       | migrated                        | open it                |
/// | nothing            | new box                         | create `x_enc`         |
///
/// Why care so much: the `sync_queue` / `sync_dead_letters` boxes hold
/// writes that are not on the server yet; losing them loses user data.
///
/// Opening a box with the wrong cipher does not throw in Hive: the frames
/// fail their checksum and crash recovery silently truncates the box. So
/// the plain files are never opened with a cipher and vice versa.
abstract final class EncryptedBoxes {
  static const encSuffix = '_enc';
  static const tmpSuffix = '_tmp';

  /// Opens every box in [names] (public names, as used by LocalStore)
  /// from [dir], which must already be `Hive.init`-ed. Returns them by
  /// public name.
  static Future<Map<String, Box<String>>> open({
    required String dir,
    required Iterable<String> names,
    required CipherKeyStore keys,
  }) async {
    final key = await _key(dir, keys);
    final cipher = HiveAesCipher(key);
    final out = <String, Box<String>>{};
    for (final name in names) {
      await _migrate(dir, name.toLowerCase(), cipher);
      out[name] = await Hive.openBox<String>(
        '${name.toLowerCase()}$encSuffix',
        encryptionCipher: cipher,
      );
    }
    return out;
  }

  /// The saved key, or a new one. A new key while encrypted files exist
  /// means the keystore lost the old key (factory reset of the keystore,
  /// restored backup of the app data without the keystore, ...): those
  /// files can never be read again, so they are deleted up front instead
  /// of letting Hive truncate them silently. The server still has every
  /// synced row; only unsent writes are lost, which is unavoidable then.
  static Future<List<int>> _key(String dir, CipherKeyStore keys) async {
    final saved = await keys.read();
    if (saved != null) return saved;
    final orphans = _files(dir)
        .where((f) => _base(f).endsWith(encSuffix))
        .toList();
    for (final f in orphans) {
      debugPrint('EncryptedBoxes: key lost, deleting unreadable ${_base(f)}');
      await Hive.deleteBoxFromDisk(_base(f), path: dir);
    }
    final key = Hive.generateSecureKey();
    await keys.write(key);
    // Read back: a keystore that silently fails to persist would make us
    // encrypt with a key we lose at the next start.
    final check = await keys.read();
    if (check == null || !listEquals(check, key)) {
      throw StateError('Could not persist the cache encryption key');
    }
    return key;
  }

  static Future<void> _migrate(
    String dir,
    String name,
    HiveCipher cipher,
  ) async {
    final enc = '$name$encSuffix';
    final tmp = '$name$tmpSuffix';
    final hasPlain = await Hive.boxExists(name, path: dir);
    if (!hasPlain) {
      // Nothing to migrate. A tmp without its plain source is a leftover
      // from a run that never got to rename it: its source is gone, so it
      // can't be trusted to be complete.
      if (await Hive.boxExists(tmp, path: dir)) {
        await Hive.deleteBoxFromDisk(tmp, path: dir);
      }
      return;
    }
    if (await Hive.boxExists(enc, path: dir)) {
      // The encrypted copy was finished (renamed) before a crash.
      await Hive.deleteBoxFromDisk(name, path: dir);
      return;
    }
    if (await Hive.boxExists(tmp, path: dir)) {
      await Hive.deleteBoxFromDisk(tmp, path: dir);
    }

    final plain = await Hive.openBox<String>(name, path: dir);
    final entries = Map<dynamic, String>.of(plain.toMap());
    await plain.close();

    final copy = await Hive.openBox<String>(
      tmp,
      encryptionCipher: cipher,
      path: dir,
    );
    await copy.putAll(entries);
    await copy.flush();
    await copy.close();

    // The atomic step: from here on the encrypted copy is the truth.
    await File(_path(dir, tmp)).rename(_path(dir, enc));
    await _deleteIfExists(File('$dir${Platform.pathSeparator}$tmp.lock'));
    await Hive.deleteBoxFromDisk(name, path: dir);
  }

  static String _path(String dir, String box) =>
      '$dir${Platform.pathSeparator}$box.hive';

  static Iterable<File> _files(String dir) {
    final d = Directory(dir);
    if (!d.existsSync()) return const [];
    return d.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.hive'),
    );
  }

  static String _base(File f) {
    final name = f.uri.pathSegments.last;
    return name.substring(0, name.length - '.hive'.length);
  }

  static Future<void> _deleteIfExists(File f) async {
    if (await f.exists()) await f.delete();
  }
}
