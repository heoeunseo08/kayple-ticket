import 'package:flutter/material.dart';
import '../controllers/my_reservations_controller.dart';
import '../models/reservation.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'widgets/common.dart';

/// View: 내 예약 (내 프로필에서 들어옴. 로그아웃은 프로필 화면에 있다)
class MyScreen extends StatefulWidget {
  const MyScreen({super.key});
  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  final c = MyReservationsController();

  @override
  void initState() {
    super.initState();
    c.load();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내 예약')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) => RefreshIndicator(
          onRefresh: c.load,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (c.error != null)
              ErrorBox(c.error!, onRetry: c.canRetry ? c.load : null)
            else if (c.items == null)
              loading
            else if (c.items!.isEmpty)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('아직 예약한 티켓이 없어요.', style: muted)))
            else
              for (final r in c.items!) _ReservationRow(r),
          ]),
        ),
      ),
    );
  }
}

class _ReservationRow extends StatelessWidget {
  final Reservation r;
  const _ReservationRow(this.r);
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: r.confirmed ? 1 : 0.6,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Poster(url: r.posterUrl, title: r.ticketTitle, width: 80, height: 110),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _ResBadge(r.confirmed),
                const SizedBox(height: 2),
                Text(r.ticketTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(kst(r.showStartsAt, year: true), style: muted),
                Text('${r.venue} · ${r.quantity}매', style: muted),
                const SizedBox(height: 4),
                Text(won(r.totalPrice), style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
        ),
      );
}

class _ResBadge extends StatelessWidget {
  final bool ok;
  const _ResBadge(this.ok);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(color: ok ? AppColors.accentSoft : AppColors.raised, borderRadius: BorderRadius.circular(999)),
        child: Text(ok ? '예약 확정' : '취소됨', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ok ? AppColors.accent : AppColors.muted)),
      );
}
