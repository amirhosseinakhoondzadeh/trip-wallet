/// The current time, behind a class so tests can fix it.
class Clock {
  const Clock();

  DateTime now() => DateTime.now();
}

class FixedClock implements Clock {
  const FixedClock(this.value);

  final DateTime value;

  @override
  DateTime now() => value;
}
