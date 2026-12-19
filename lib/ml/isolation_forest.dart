import 'dart:math';


double isolationPathNormalizer(int n) {
  if (n <= 1) return 0;
  if (n == 2) return 1;
  var harmonic = 0.0;
  for (var k = 1; k <= n - 1; k++) {
    harmonic += 1.0 / k;
  }
  return 2 * harmonic - (2 * (n - 1) / n);
}

class _Node {
  _Node.leaf(this.size);
  _Node.split(this.feature, this.split, this.left, this.right) : size = 0;

  final int size;
  int? feature;
  double? split;
  _Node? left;
  _Node? right;

  bool get isLeaf => left == null;
}

class IsolationForest {
  IsolationForest._(this._trees, this._normalizer);

  final List<_Node> _trees;
  final double _normalizer;

  static const defaultTrees = 100;

  factory IsolationForest.fit(
    List<List<double>> rows, {
    int trees = defaultTrees,
    Random? random,
  }) {
    if (rows.isEmpty) {
      return IsolationForest._(const [], 0);
    }
    final rng = random ?? Random(0x150F);
    final psi = min(256, rows.length);
    final limit = (log(psi) / ln2).ceil();
    final built = <_Node>[];
    for (var t = 0; t < trees; t++) {
      built.add(_grow(_sample(rows, psi, rng), 0, limit, rng));
    }
    return IsolationForest._(built, isolationPathNormalizer(psi));
  }

  double score(List<double> row) {
    if (_trees.isEmpty || _normalizer == 0) return 0.5;
    var path = 0.0;
    for (final tree in _trees) {
      path += _path(row, tree, 0);
    }
    return pow(2.0, -(path / _trees.length) / _normalizer).toDouble();
  }
}

List<List<double>> _sample(List<List<double>> rows, int psi, Random rng) {
  final copy = [...rows];
  for (var i = copy.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final tmp = copy[i];
    copy[i] = copy[j];
    copy[j] = tmp;
  }
  return copy.take(psi).toList();
}

_Node _grow(List<List<double>> rows, int depth, int limit, Random rng) {
  if (rows.length <= 1 || depth >= limit) {
    return _Node.leaf(rows.length);
  }
  final order = List<int>.generate(rows.first.length, (i) => i)..shuffle(rng);
  int? feature;
  double? low;
  double? high;
  for (final q in order) {
    var minV = rows.first[q];
    var maxV = minV;
    for (final row in rows) {
      final v = row[q];
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }
    if (maxV > minV) {
      feature = q;
      low = minV;
      high = maxV;
      break;
    }
  }
  if (feature == null || low == null || high == null) {
    return _Node.leaf(rows.length);
  }
  final split = low + rng.nextDouble() * (high - low);
  final left = <List<double>>[];
  final right = <List<double>>[];
  for (final row in rows) {
    if (row[feature] < split) {
      left.add(row);
    } else {
      right.add(row);
    }
  }
  if (left.isEmpty || right.isEmpty) return _Node.leaf(rows.length);
  return _Node.split(
    feature,
    split,
    _grow(left, depth + 1, limit, rng),
    _grow(right, depth + 1, limit, rng),
  );
}

double _path(List<double> row, _Node node, int depth) {
  if (node.isLeaf) return depth + isolationPathNormalizer(node.size);
  if (row[node.feature!] < node.split!) {
    return _path(row, node.left!, depth + 1);
  }
  return _path(row, node.right!, depth + 1);
}
