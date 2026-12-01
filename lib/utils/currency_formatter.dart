String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final absStr = amount.abs().toString();
  final buffer = StringBuffer();

  for (int i = 0; i < absStr.length; i++) {
    if (i > 0 && (absStr.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(absStr[i]);
  }

  return '${isNegative ? '-' : ''}Rp ${buffer.toString()}';
}