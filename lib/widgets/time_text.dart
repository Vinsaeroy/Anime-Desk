/// Format waktu relatif berbahasa Indonesia.
String agoText(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays < 30) return '${d.inDays} hari lalu';
  return dateText(t);
}

String untilText(DateTime t) {
  final d = t.difference(DateTime.now());
  if (d.isNegative) return 'sudah tayang';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lagi';
  if (d.inHours < 24) return '${d.inHours} jam ${d.inMinutes % 60} menit lagi';
  return '${d.inDays} hari ${d.inHours % 24} jam lagi';
}

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String dayName(DateTime t) => _days[t.weekday - 1];
String dateText(DateTime t) => '${t.day} ${_months[t.month - 1]} ${t.year}';
String clockText(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
