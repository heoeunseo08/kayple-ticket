import 'package:flutter/material.dart';
import 'api.dart';

class Poster extends StatelessWidget {
  final String? url;
  final String title;
  final double width, height;
  const Poster({super.key, this.url, required this.title, required this.width, required this.height});
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF8B7CF6), Color(0xFF5B3DF5)])),
      child: Text(title.length > 2 ? title.substring(0, 2) : title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: url == null
          ? fallback
          : Image.network(url!, width: width, height: height, fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (c, child, p) => p == null ? child : Container(width: width, height: height, color: const Color(0xFFE5E7EB))),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'ON_SALE' => (const Color(0xFFECFDF5), const Color(0xFF047857)),
      'COMING_SOON' => (const Color(0xFFEFF6FF), const Color(0xFF1D4ED8)),
      _ => (const Color(0xFFF3F4F6), const Color(0xFF6B7280)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(statusLabel[status] ?? status, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorBox(this.message, {super.key, this.onRetry});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text(message, style: const TextStyle(color: Color(0xFFB91C1C)))),
          if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('다시 시도')),
        ]),
      );
}

const muted = TextStyle(color: Color(0xFF6B7280), fontSize: 13);
const loading = Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
