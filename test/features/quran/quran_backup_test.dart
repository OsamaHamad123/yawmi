import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/backup/data/supabase_backup_service.dart';
import 'package:yawmi/features/backup/domain/backup_format.dart';

class _MockAuth extends Mock implements AuthRepository {}

void main() {
  test('the Quran tables are in the backup', () {
    final names = BackupFormat.tables.map((t) => t.name);
    expect(names, containsAll(['quran_progress', 'hifz_weeks']));
  });

  test('a table not migrated yet backs up as empty instead of failing', () async {
    final tmp = await Directory.systemTemp.createTemp('yawmi_quran_backup');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final auth = _MockAuth();
    when(() => auth.userId).thenReturn('u1');
    File? shared;
    final service = SupabaseBackupService(
      SupabaseClient('http://localhost', 'test-key'),
      auth,
      fetchPage: (table, uid, orderBy, from, to) async {
        if (table == 'hifz_weeks') {
          throw const PostgrestException(message: 'no table', code: 'PGRST205');
        }
        return table == 'days' && from == 0
            ? [
                {'user_id': 'u1', 'date': '2026-12-10', 'quran_pages': 3},
              ]
            : <Map<String, dynamic>>[];
      },
      share: (f) async => shared = f,
      now: () => DateTime.utc(2026, 12, 10),
      tempDir: () async => tmp,
    );
    await service.exportBackup();
    final file = BackupFormat.decode(await shared!.readAsString());
    expect(file.tables['days'], hasLength(1));
    expect(file.tables['hifz_weeks'], isEmpty);
  });
}
