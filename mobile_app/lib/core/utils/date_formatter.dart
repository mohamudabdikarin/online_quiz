class DateFormatter {
  static String getTimeAgo(String? timestamp) {
    if (timestamp == null) return 'No activity';
    try {
      final date = DateTime.parse(timestamp).toLocal();
      final diff = DateTime.now().difference(date);
      
      if (diff.inDays > 7) return '${(diff.inDays / 7).floor()}w ago';
      if (diff.inDays > 0) return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    } catch (e) {
      return 'Recent';
    }
  }
}
