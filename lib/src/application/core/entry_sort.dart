/// How lists of files and folders are ordered.
enum EntrySort { size, changed }

/// Orders oldest first; unknown dates go last.
int compareOldestFirst(DateTime? a, DateTime? b) {
  if (a == null) return b == null ? 0 : 1;
  if (b == null) return -1;
  return a.compareTo(b);
}
