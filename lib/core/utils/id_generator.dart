import 'dart:math';

/// Short random identifiers for locally created records.
class IdGenerator {
  IdGenerator({Random? random, DateTime Function()? clock})
    : _random = random ?? Random.secure(),
      _clock = clock ?? DateTime.now;

  final Random _random;
  final DateTime Function() _clock;

  String next() {
    final time = _clock().microsecondsSinceEpoch.toRadixString(36);
    final noise = List.generate(
      4,
      (_) => _random.nextInt(36).toRadixString(36),
    ).join();
    return '$time$noise';
  }
}
