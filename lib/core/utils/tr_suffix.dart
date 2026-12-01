/// Türkçe belirtme hâli eki (-ı/-i/-u/-ü) sayının okunuşuna göre: 9'u, 8’i,
/// 12'yi, 10’u. Yalnızca `tr` metinlerindeki `{required_acc}` argümanı için.
String trAccusative(int n) {
  const ones = {
    1: 'i',
    2: 'yi',
    3: 'ü',
    4: 'ü',
    5: 'i',
    6: 'yı',
    7: 'yi',
    8: 'i',
    9: 'u',
  };
  const tens = {
    1: 'u',
    2: 'yi',
    3: 'u',
    4: 'ı',
    5: 'yi',
    6: 'ı',
    7: 'i',
    8: 'i',
    9: 'ı',
  };
  final abs = n.abs();
  final String suffix;
  if (abs == 0) {
    suffix = 'ı';
  } else if (abs % 10 != 0) {
    suffix = ones[abs % 10]!;
  } else if (abs % 100 != 0) {
    suffix = tens[(abs ~/ 10) % 10]!;
  } else if (abs % 1000 != 0) {
    suffix = 'ü';
  } else {
    suffix = 'i';
  }
  return "$n'$suffix";
}
