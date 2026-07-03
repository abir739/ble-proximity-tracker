class AlertSettings {
  const AlertSettings({
    required this.thresholdMeters,
    required this.sustainDuration,
  });

  static const defaults = AlertSettings(
    thresholdMeters: 3.0,
    sustainDuration: Duration(seconds: 10),
  );

  final double thresholdMeters;
  final Duration sustainDuration;

  AlertSettings copyWith({double? thresholdMeters, Duration? sustainDuration}) {
    return AlertSettings(
      thresholdMeters: thresholdMeters ?? this.thresholdMeters,
      sustainDuration: sustainDuration ?? this.sustainDuration,
    );
  }
}
