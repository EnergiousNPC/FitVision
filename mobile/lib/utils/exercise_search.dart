import '../models/exercise.dart';

/// Filters [exercises] locally by [query] using case-insensitive, partial,
/// and typo-tolerant matching on [Exercise.name].
List<Exercise> searchExercises(List<Exercise> exercises, String query) {
  return searchByName<Exercise>(exercises, query, (e) => e.name);
}

/// Filters [items] locally by [query] using case-insensitive, partial,
/// and typo-tolerant matching on the string returned by [nameSelector].
List<T> searchByName<T>(
  List<T> items,
  String query,
  String Function(T item) nameSelector,
) {
  final normalizedQuery = _normalize(query);
  if (normalizedQuery.isEmpty) {
    return items;
  }

  final queryTokens = normalizedQuery.split(' ');
  final exactMatches = <T>[];
  final fuzzyMatches = <T>[];

  for (final item in items) {
    final normalizedName = _normalize(nameSelector(item));
    if (normalizedName.isEmpty) {
      continue;
    }

    if (normalizedName.contains(normalizedQuery)) {
      exactMatches.add(item);
      continue;
    }

    final nameTokens = normalizedName.split(' ');
    var allTokensMatch = true;
    var usedFuzzy = false;

    for (final qToken in queryTokens) {
      if (normalizedName.contains(qToken)) {
        continue;
      }
      if (qToken.length >= 3 && _matchesAnyTokenFuzzy(qToken, nameTokens)) {
        usedFuzzy = true;
        continue;
      }
      allTokensMatch = false;
      break;
    }

    if (allTokensMatch) {
      if (usedFuzzy) {
        fuzzyMatches.add(item);
      } else {
        exactMatches.add(item);
      }
    }
  }

  return [...exactMatches, ...fuzzyMatches];
}

String _normalize(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _matchesAnyTokenFuzzy(String queryToken, List<String> nameTokens) {
  final maxDistance = queryToken.length <= 5 ? 1 : 2;
  for (final nameToken in nameTokens) {
    if ((queryToken.length - nameToken.length).abs() > maxDistance) {
      continue;
    }
    if (_damerauLevenshtein(queryToken, nameToken) <= maxDistance) {
      return true;
    }
  }
  return false;
}

int _damerauLevenshtein(String a, String b) {
  final m = a.length;
  final n = b.length;
  if (m == 0) return n;
  if (n == 0) return m;

  final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
  for (var i = 0; i <= m; i++) {
    dp[i][0] = i;
  }
  for (var j = 0; j <= n; j++) {
    dp[0][j] = j;
  }

  for (var i = 1; i <= m; i++) {
    for (var j = 1; j <= n; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var best = dp[i - 1][j] + 1;
      final ins = dp[i][j - 1] + 1;
      final sub = dp[i - 1][j - 1] + cost;
      if (ins < best) best = ins;
      if (sub < best) best = sub;

      if (i > 1 &&
          j > 1 &&
          a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
          a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
        final trans = dp[i - 2][j - 2] + 1;
        if (trans < best) best = trans;
      }
      dp[i][j] = best;
    }
  }

  return dp[m][n];
}
