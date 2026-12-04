import 'package:flutter/material.dart';
import '../controllers/profile_controller.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'my_reservations_view.dart';
import 'widgets/common.dart';

/// View: 내 프로필 → 내 예약
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final c = ProfileController();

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

  Future<void> _logout() async {
    await c.logout();
    if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
  }

  Future<void> _openMy() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const MyScreen()));
    c.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내 프로필')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final items = c.reservations;
          final upcoming = c.upcoming();
          return RefreshIndicator(
            onRefresh: c.load,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (c.error != null) ErrorBox(c.error!, onRetry: c.canRetry ? c.load : null),
              if (c.me == null) loading else _MemberCard(c),
              const SizedBox(height: 14),
              Row(children: [
                _Stat(items == null ? '–' : '${c.confirmed.length}', '예약 확정'),
                const SizedBox(width: 8),
                _Stat(items == null ? '–' : '${upcoming.length}', '다가오는 공연'),
                const SizedBox(width: 8),
                _Stat(items == null ? '–' : won(c.totalPaid), '총 결제', small: true),
              ]),
              const SizedBox(height: 14),
              Material(
                shape: RoundedRectangleBorder(side: const BorderSide(color: AppColors.line), borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  title: const Text('내 예약', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(items == null
                      ? '불러오는 중…'
                      : '예약 ${items.length}건${upcoming.isNotEmpty ? ' · 다가오는 공연 ${kst(upcoming.first.showStartsAt)}' : ''}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openMy,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)), onPressed: _logout, child: const Text('로그아웃')),
              const SizedBox(height: 8),
              const Text('계정과 예약은 가입 14일 뒤 자동으로 지워져요.', style: muted),
            ]),
          );
        },
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  final ProfileController c;
  const _MemberCard(this.c);
  @override
  Widget build(BuildContext context) {
    final u = c.me!;
    final p = Theme.of(context).colorScheme.primary;
    const onP = TextStyle(color: Colors.white);
    Widget fact(String k, String v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: onP.copyWith(fontSize: 12)),
            Text(v, style: onP.copyWith(fontWeight: FontWeight.w700)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.base,
            child: Text(u.name.isEmpty ? '?' : u.name.substring(0, 1), style: TextStyle(color: p, fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u.name, style: onP.copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
              Text('@${u.username}', style: onP.copyWith(fontSize: 13)),
            ]),
          ),
        ]),
        const Divider(height: 28, color: Colors.white54),
        Row(children: [
          fact('연락처', maskPhone(u.phone)),
          fact('가입일', u.createdAt.isEmpty ? '-' : kstDate(u.createdAt)),
        ]),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  final bool small;
  const _Stat(this.value, this.label, {this.small = false});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontSize: small ? 14 : 20, fontWeight: FontWeight.w800))),
            Text(label, style: muted),
          ]),
        ),
      );
}
