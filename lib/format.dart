String formatTzd(int micro) {
  final whole = micro ~/ 1000000;
  final frac = (micro % 1000000).toString().padLeft(6, '0');
  var f = frac.replaceFirst(RegExp(r'0+$'), '');
  if (f.length < 2) {
    f = f.padRight(2, '0');
  }
  return '${_group(whole.toString())}.$f';
}

String _group(String s) {
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      b.write(',');
    }
    b.write(s[i]);
  }
  return b.toString();
}

String _two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime d) {
  final t = d.toLocal();
  return '${t.year}-${_two(t.month)}-${_two(t.day)} '
      '${_two(t.hour)}:${_two(t.minute)}';
}