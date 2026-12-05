/// `item_progress.status`. Items without a progress row are [todo].
enum ItemStatus {
  todo,
  doing,
  done;

  /// The chip cycles todo → doing → done → todo on every tap.
  ItemStatus get next => ItemStatus.values[(index + 1) % ItemStatus.values.length];

  static ItemStatus parse(String? value) =>
      ItemStatus.values.firstWhere((s) => s.name == value, orElse: () => ItemStatus.todo);
}
