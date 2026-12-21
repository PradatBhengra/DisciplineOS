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
