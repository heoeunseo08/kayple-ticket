import 'package:flutter/material.dart';
import '../models/reservation.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'profile_view.dart';
import 'widgets/common.dart';

/// View: 예약 완료. 받은 예약을 보여 주기만 해서 Controller 가 필요 없다.
class DoneScreen extends StatelessWidget {
  final Reservation reservation;
  const DoneScreen({super.key, required this.reservation});
  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final p = Theme.of(context).colorScheme.primary;
    Widget kv(String k, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 90, child: Text(k, style: muted.copyWith(fontSize: 14))),
            Expanded(child: Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w400))),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('예약 완료'), automaticallyImplyLeading: false),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const SizedBox(height: 16),
        CircleAvatar(radius: 28, backgroundColor: p, child: const Icon(Icons.check, color: Colors.white, size: 32)),
        const SizedBox(height: 8),
        const Center(child: Text('예약이 완료됐어요', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Poster(url: r.posterUrl, title: r.ticketTitle, width: 60, height: 84),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.ticketTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(r.venue, style: muted),
                ]),
              ),
            ]),
            const Divider(height: 24),
            kv('예약 번호', r.id),
            kv('관람 일시', kst(r.showStartsAt, year: true)),
            kv('매수', '${r.quantity}매'),
            kv('결제 금액', won(r.totalPrice), bold: true),
          ]),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
          child: const Text('내 프로필 보기'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
          onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
          child: const Text('홈으로'),
        ),
      ]),
    );
  }
}
