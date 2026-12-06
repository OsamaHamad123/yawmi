/// `item_progress.status`. Items without a progress row are [todo].
enum ItemStatus {
  todo,
  doing,
  done;

  /// A tap moves todo → doing → done; on done it steps back to doing.
  /// Never done → todo: one stray tap must not silently erase progress
  /// (UX audit 2026-12-06). Long-press on the pill marks done / todo.
  ItemStatus get next => switch (this) {
    todo => doing,
    doing => done,
    done => doing,
  };

  /// Long-press: straight to done, or back to todo from done.
  ItemStatus get jump => this == done ? todo : done;

  static ItemStatus parse(String? value) =>
      ItemStatus.values.firstWhere((s) => s.name == value, orElse: () => ItemStatus.todo);
}
