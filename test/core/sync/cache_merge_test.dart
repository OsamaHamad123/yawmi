import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/sync/cache_merge.dart';

void main() {
  group('mergeServerSlice', () {
    test('server rows replace the cache, except pending ones', () {
      final m = mergeServerSlice(
        server: {
          'a': {'v': 1},
          'b': {'v': 2},
        },
        cachedBefore: ['a', 'b'],
        pending: {'b'},
      );
      expect(m.put.keys, ['a']);
      expect(m.delete, isEmpty);
    });

    test('rows deleted elsewhere leave the cache', () {
      final m = mergeServerSlice(
        server: {
          'a': {'v': 1},
        },
        cachedBefore: ['a', 'gone'],
        pending: {},
      );
      expect(m.delete, {'gone'});
    });

    test('an unsent local add is not deleted just because the server lacks it', () {
      final m = mergeServerSlice(
        server: {},
        cachedBefore: ['offline-add'],
        pending: {'offline-add'},
      );
      expect(m.delete, isEmpty);
    });

    test('rows cached after the fetch started are never deleted', () {
      // 'new' was added (and maybe already flushed) while the request ran.
      final m = mergeServerSlice(server: {}, cachedBefore: ['old'], pending: {});
      expect(m.delete, {'old'});
      expect(m.delete.contains('new'), isFalse);
    });
  });

  group('changedColumns', () {
    test('no previous row = everything', () {
      expect(changedColumns(null, {'a': 1}), {'a': 1});
    });

    test('only columns that differ, including newly present ones', () {
      expect(
        changedColumns({'fajr': true, 'gym': false}, {'fajr': true, 'gym': true, 'note': 'x'}),
        {'gym': true, 'note': 'x'},
      );
    });

    test('a column reset to null counts as a change', () {
      expect(changedColumns({'sleep_at': '23:00:00'}, {'sleep_at': null}), {'sleep_at': null});
    });

    test('lists (JSON arrays) compare by content', () {
      expect(
        changedColumns(
          {
            'late_prayers': ['fajr'],
          },
          {
            'late_prayers': ['fajr'],
          },
        ),
        isEmpty,
      );
      expect(
        changedColumns(
          {
            'late_prayers': ['fajr'],
          },
          {'late_prayers': <String>[]},
        ),
        {'late_prayers': <String>[]},
      );
    });
  });
}
