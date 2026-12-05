/// Cross-feature contract: how many roadmap items + free tasks are still open
/// this week (read from cache, synchronous). Implemented by the week feature,
/// used by the 07:30 notification. Check `sl.isRegistered<OpenTasksCounter>()`.
abstract interface class OpenTasksCounter {
  int openThisWeek();
}
