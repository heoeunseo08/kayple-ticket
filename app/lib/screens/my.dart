import 'package:flutter/material.dart';
import '../api.dart';
import '../widgets.dart';

class MyScreen extends StatefulWidget {
  const MyScreen({super.key});
  @override
  State<MyScreen> createState() => _MyState();
}

class _MyState extends State<MyScreen> {
  List<Reservation>? items;
  String? err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => err = null);
    try {
      final r = await Api.myReservations();
      if (mounted) setState(() => items = r);
    } on ApiError catch (e) {
      if (mounted) setState(() => err = e.message);
    }
  }

  Future<void> _logout() async {
    await Api.logout();
    if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final u = Session.instance.user;
    return Scaffold(
      appBar: AppBar(title: const Text('내 예약'), actions: [TextButton(onPressed: _logout, child: const Text('로그아웃'))]),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (u != null) Text('${u.name}님 (${u.username})', style: muted.copyWith(fontSize: 14)),
          if (err != null)
            ErrorBox(err!, onRetry: Session.instance.loggedIn ? _load : null)
          else if (items == null)
            loading
          else if (items!.isEmpty)
            const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('아직 예약한 티켓이 없어요.', style: muted)))
          else
            for (final r in items!)
              Opacity(
                opacity: r.status == 'CANCELLED' ? 0.6 : 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB)))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Poster(url: r.posterUrl, title: r.ticketTitle, width: 80, height: 110),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _ResBadge(r.status),
                      const SizedBox(height: 2),
                      Text(r.ticketTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(kst(r.showStartsAt, year: true), style: muted),
                      Text('${r.venue} · ${r.quantity}매', style: muted),
                      const SizedBox(height: 4),
                      Text(won(r.totalPrice), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ])),
                  ]),
                ),
              ),
        ]),
      ),
    );
  }
}

class _ResBadge extends StatelessWidget {
  final String status;
  const _ResBadge(this.status);
  @override
  Widget build(BuildContext context) {
    final ok = status == 'CONFIRMED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: ok ? const Color(0xFFECFDF5) : const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(4)),
      child: Text(ok ? '예약 확정' : '취소됨',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ok ? const Color(0xFF047857) : const Color(0xFF6B7280))),
    );
  }
}
