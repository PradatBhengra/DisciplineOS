// Week keys match the server and website: the local date of the week's Sunday.
const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

String _pad(int n) => n.toString().padLeft(2, '0');
String dateKey(DateTime d) => '${d.year}-${_pad(d.month)}-${_pad(d.day)}';

/// Sunday of the week containing [now], moved by [offset] weeks.
DateTime weekStart(DateTime now, [int offset = 0]) =>
    DateTime(now.year, now.month, now.day - (now.weekday % 7) + offset * 7); // Dart weekday: Mon=1..Sun=7

String weekKey(DateTime now, [int offset = 0]) => dateKey(weekStart(now, offset));

String todayName(DateTime now) => dayNames[now.weekday % 7];

String checkKey(String habitId, String weekKey, String day) => '${habitId}_${weekKey}_$day';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "4 Jan", with the year when it isn't this year.
String shortDate(DateTime d, DateTime now) => '${d.day} ${_months[d.month - 1]}${d.year == now.year ? '' : ' ${d.year}'}';

/// A saved deadline (YYYY-MM-DD) in the words a student thinks in.
({String text, bool overdue}) dueLabel(String deadline, DateTime now) {
  final d = DateTime.tryParse(deadline);
  if (d == null) return (text: deadline, overdue: false);
  // UTC so a daylight-saving change can't make a day 23 hours long
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  if (days < 0) return (text: 'Overdue ${-days} ${days == -1 ? 'day' : 'days'}', overdue: true);
  final text = switch (days) { 0 => 'Due today', 1 => 'Due tomorrow', < 7 => '${todayName(d)}, in $days days', _ => shortDate(d, now) };
  return (text: text, overdue: false);
}
