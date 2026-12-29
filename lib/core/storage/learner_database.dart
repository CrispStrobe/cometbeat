/// Keys are already scoped to one learner. A null value deletes the key.
/// Backends publish an entire batch or none of it.
abstract interface class LearnerDatabase {
  Future<String?> read(String key);
  Future<void> commit(Map<String, String?> changes);

  /// Publish the new profile list and remove that learner in one transaction.
  Future<void> deletePrefix(
    String prefix, {
    Map<String, String> metadata = const {},
  });
  void close();
}
