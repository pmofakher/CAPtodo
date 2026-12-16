String formatClock(int minutes, {bool use24HourFormat = false}) {
  final hour = minutes ~/ 60;
  final minute = (minutes % 60).toString().padLeft(2, '0');
  if (use24HourFormat) return '${hour.toString().padLeft(2, '0')}:$minute';
  return '${hour % 12 == 0 ? 12 : hour % 12}:$minute ${hour < 12 ? 'AM' : 'PM'}';
}
