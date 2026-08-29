import 'dart:math';

/// Generates collision-resistant client folios.
///
/// GLPI's ticket ID remains the authoritative unique identifier. A backend
/// uniqueness constraint is still required if the folio itself must be a
/// mathematically unique business key across devices.
class ReceiptFolioGenerator {
  const ReceiptFolioGenerator._();

  static final Random _random = Random.secure();
  static int _sequence = 0;

  static String generate({DateTime? timestamp, int? sequence, int? entropy}) {
    final now = (timestamp ?? DateTime.now()).toLocal();
    final sequencePart = sequence ?? (_sequence = (_sequence + 1) & 0xFFFFFF);
    final randomPart = entropy ?? _random.nextInt(0x1000000);
    final date =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
    final time =
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}'
        '${(now.millisecond * 1000 + now.microsecond).toString().padLeft(6, '0')}';
    final suffix =
        '${sequencePart.toRadixString(16).padLeft(6, '0')}'
                '${randomPart.toRadixString(16).padLeft(6, '0')}'
            .toUpperCase();
    return 'RES-$date-$time-$suffix';
  }
}
