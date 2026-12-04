import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../utils/format.dart';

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
      color: AppColors.raised,
      child: Text(title.length > 2 ? title.substring(0, 2) : title,
          style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: url == null
          ? fallback
          : Image.network(url!, width: width, height: height, fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (c, child, p) => p == null ? child : Container(width: width, height: height, color: AppColors.line)),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'ON_SALE' => (AppColors.okSoft, AppColors.ok),
      'COMING_SOON' => (AppColors.soonSoft, AppColors.soon),
      _ => (AppColors.raised, AppColors.off),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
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
        decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text(message, style: const TextStyle(color: AppColors.error))),
          if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('다시 시도')),
        ]),
      );
}

const muted = TextStyle(color: AppColors.muted, fontSize: 13);
const loading = Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));

/// 내 프로필 아이콘 버튼 (웹의 ProfileLink, Figma 앱바의 icon/profile 과 같은 역할)
class ProfileButton extends StatelessWidget {
  final VoidCallback onPressed;
  const ProfileButton({super.key, required this.onPressed});
  @override
  Widget build(BuildContext context) =>
      IconButton(tooltip: '내 프로필', onPressed: onPressed, icon: const Icon(Icons.person_outline_rounded, color: AppColors.text));
}
