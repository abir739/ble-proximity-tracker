// The finder's Vibrate / Sound toggles. Saved, so they survive a restart.
class FinderFeedbackSettings {
  const FinderFeedbackSettings({this.vibrate = true, this.sound = false});

  // Vibration on, sound off: buzzing is useful without being disruptive.
  static const defaults = FinderFeedbackSettings();

  final bool vibrate;
  final bool sound;

  bool get isAnyOn => vibrate || sound;

  FinderFeedbackSettings copyWith({bool? vibrate, bool? sound}) =>
      FinderFeedbackSettings(
        vibrate: vibrate ?? this.vibrate,
        sound: sound ?? this.sound,
      );

  @override
  bool operator ==(Object other) =>
      other is FinderFeedbackSettings &&
      other.vibrate == vibrate &&
      other.sound == sound;

  @override
  int get hashCode => Object.hash(vibrate, sound);
}
