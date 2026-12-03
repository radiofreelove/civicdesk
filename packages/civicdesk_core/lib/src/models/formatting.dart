import 'enums.dart';

/// Normalizes redundant fee copy into crisp sentence-case labels shared by Web
/// and Flutter.
String normalizeFeeLabel(String feeLabel) => switch (feeLabel.trim()) {
  r'$0' || r'$0 free' => 'Free',
  r'$0 form' => 'Free form',
  r'$0 application' => 'Free application',
  final other => other,
};

/// Formats delivery channels into a single natural sentence-case phrase.
String formatChannelsPhrase(List<ChannelId> channels) {
  if (channels.isEmpty) return '';
  final lowered = [
    for (final ch in channels)
      switch (ch) {
        ChannelId.online => 'online',
        ChannelId.phone711 => 'phone/711',
        ChannelId.mail => 'mail',
        ChannelId.inPerson => 'in person',
      },
  ];
  final first = lowered.first;
  final capitalizedFirst = '${first[0].toUpperCase()}${first.substring(1)}';
  if (lowered.length == 1) {
    return capitalizedFirst;
  }
  if (lowered.length == 2) {
    return '$capitalizedFirst or ${lowered[1]}';
  }
  return [capitalizedFirst, ...lowered.skip(1)].join(', ');
}
