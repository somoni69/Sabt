import 'dart:math' as math;

import 'package:flutter/services.dart';

/// Форматирование таджикских номеров: код +992 и 9 локальных цифр (`+992 935 12 40 18`).
abstract final class TjPhone {
  static const countryCode = '992';
  static const length = 9;

  static String digits(String? input) {
    if (input == null) return '';
    final trimmed = input.trim();
    final hasPlus = trimmed.startsWith('+');
    var d = trimmed.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00$countryCode') && d.length > length + 2) {
      d = d.substring(2 + countryCode.length);
    } else if (d.startsWith(countryCode) && (hasPlus || d.length > length)) {
      d = d.substring(countryCode.length);
    } else if (!hasPlus &&
        d.length == length + 1 &&
        (d.startsWith('8') || d.startsWith('0'))) {
      d = d.substring(1);
    }
    return d.length > length ? d.substring(0, length) : d;
  }

  static String edited(String previous, String next, {int? cursor}) {
    final inserted = _inserted(previous, next, cursor);
    final pasted = inserted.replaceAll(RegExp(r'\D'), '');
    if (pasted.isNotEmpty &&
        (inserted.trimLeft().startsWith('+') ||
            digits(inserted).length == length)) {
      return digits(inserted);
    }
    final before = previous.replaceAll(RegExp(r'\D'), '');
    final after = next.replaceAll(RegExp(r'\D'), '');
    if (after.length <= length) return after;
    return before.length >= length
        ? before.substring(0, length)
        : after.substring(0, length);
  }

  static String _inserted(String previous, String next, int? cursor) {
    if (cursor == null || cursor < 0 || cursor > next.length) return next;
    final tail = next.length - cursor;
    final replacedEnd = previous.length - tail;
    if (replacedEnd < 0 ||
        previous.substring(replacedEnd) != next.substring(cursor)) {
      return next;
    }
    var start = 0;
    final limit = math.min(replacedEnd, cursor);
    while (start < limit && previous[start] == next[start]) {
      start++;
    }
    return next.substring(start, cursor);
  }

  static bool isComplete(String? input) => digits(input).length == length;

  static String formatLocal(String? input) {
    final d = digits(input);
    final parts = <String>[
      if (d.isNotEmpty) d.substring(0, d.length.clamp(0, 3)),
      if (d.length > 3) d.substring(3, d.length.clamp(3, 5)),
      if (d.length > 5) d.substring(5, d.length.clamp(5, 7)),
      if (d.length > 7) d.substring(7, d.length.clamp(7, 9)),
    ];
    return parts.join(' ');
  }

  static String pretty(String? input) {
    final local = formatLocal(input);
    return local.isEmpty ? '' : '+$countryCode $local';
  }

  /// `+992907005245` для API или `null`, если номер неполный.
  static String? e164(String? input) {
    final d = digits(input);
    return d.length == length ? '+$countryCode$d' : null;
  }
}

/// Маска для поля телефона после префикса `+992`.
class TjPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = TjPhone.formatLocal(
      TjPhone.edited(
        oldValue.text,
        newValue.text,
        cursor: newValue.selection.isValid ? newValue.selection.end : null,
      ),
    );
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
