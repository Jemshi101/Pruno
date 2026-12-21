import 'dart:math' as math;
import 'dart:ui';

/// Squarified treemap layout (Bruls, Huizing & van Wijk): splits [bounds]
/// into one rectangle per value, keeping tiles close to square. Values must
/// be sorted largest first; zero values get an empty rect.
List<Rect> squarify(List<double> values, Rect bounds) {
  final rects = List<Rect>.filled(values.length, Rect.zero);
  final total = values.fold(0.0, (s, v) => s + v);
  if (total <= 0 || bounds.isEmpty) return rects;

  final scale = bounds.width * bounds.height / total;
  final areas = [for (final v in values) v * scale];
  var free = bounds;
  var start = 0;

  double worst(int from, int to, double side) {
    var sum = 0.0;
    var maxA = 0.0;
    var minA = double.infinity;
    for (var i = from; i < to; i++) {
      sum += areas[i];
      maxA = math.max(maxA, areas[i]);
      minA = math.min(minA, areas[i]);
    }
    if (sum == 0 || minA == 0) return double.infinity;
    final s2 = side * side;
    return math.max(s2 * maxA / (sum * sum), (sum * sum) / (s2 * minA));
  }

  while (start < areas.length && free.width > 0 && free.height > 0) {
    if (areas[start] <= 0) break;
    final side = math.min(free.width, free.height);
    var end = start + 1;
    while (end < areas.length &&
        areas[end] > 0 &&
        worst(start, end + 1, side) <= worst(start, end, side)) {
      end++;
    }

    final rowArea = areas.sublist(start, end).fold(0.0, (s, a) => s + a);
    if (free.width >= free.height) {
      // Lay the row out as a column on the left.
      final w = rowArea / free.height;
      var y = free.top;
      for (var i = start; i < end; i++) {
        final h = areas[i] / w;
        rects[i] = Rect.fromLTWH(free.left, y, w, h);
        y += h;
      }
      free = Rect.fromLTRB(free.left + w, free.top, free.right, free.bottom);
    } else {
      // Lay the row out along the top.
      final h = rowArea / free.width;
      var x = free.left;
      for (var i = start; i < end; i++) {
        final w = areas[i] / h;
        rects[i] = Rect.fromLTWH(x, free.top, w, h);
        x += w;
      }
      free = Rect.fromLTRB(free.left, free.top + h, free.right, free.bottom);
    }
    start = end;
  }
  return rects;
}
