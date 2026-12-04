import 'package:flutter/material.dart';
import '../theme.dart';
import '../api.dart';
import '../widgets.dart';
import 'my.dart';

/// 내 프로필: 회원 정보(/v1/me), 예약 요약, 내 예약으로 이동, 로그아웃
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends State<ProfileScreen> {
  UserInfo? me = Session.instance.user; // 저장된 정보로 먼저 그리고 최신화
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
      final r = await Future.wait([Api.me(), Api.myReservations()]);
      if (!mounted) return;
      setState(() {
        me = r[0] as UserInfo;
        items = r[1] as List<Reservation>;
      });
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
    final p = Theme.of(context).colorScheme.primary;
    final u = me;
    final confirmed = items?.where((r) => r.status == 'CONFIRMED').toList() ?? [];
    final now = DateTime.now().toUtc();
    final upcoming = confirmed.where((r) => r.showStartsAt.isNotEmpty && DateTime.parse(r.showStartsAt).isAfter(now)).toList()
      ..sort((a, b) => a.showStartsAt.compareTo(b.showStartsAt));
    final paid = confirmed.fold<int>(0, (s, r) => s + r.totalPrice);
    const onP = TextStyle(color: Colors.white);

    Widget stat(String v, String k, {bool small = false}) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: TextStyle(fontSize: small ? 14 : 20, fontWeight: FontWeight.w800))),
              Text(k, style: muted),
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('내 프로필')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (err != null) ErrorBox(err!, onRetry: Session.instance.loggedIn ? _load : null),
          if (u == null)
            loading
          else
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(20)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(radius: 26, backgroundColor: AppColors.base,
                      child: Text(u.name.isEmpty ? '?' : u.name.substring(0, 1), style: TextStyle(color: p, fontSize: 22, fontWeight: FontWeight.w800))),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.name, style: onP.copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text('@${u.username}', style: onP.copyWith(fontSize: 13)),
                  ])),
                ]),
                const Divider(height: 28, color: Colors.white54),
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('연락처', style: onP.copyWith(fontSize: 12)),
                    Text(maskPhone(u.phone), style: onP.copyWith(fontWeight: FontWeight.w700)),
                  ])),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('가입일', style: onP.copyWith(fontSize: 12)),
                    Text(u.createdAt.isEmpty ? '-' : kstDate(u.createdAt), style: onP.copyWith(fontWeight: FontWeight.w700)),
                  ])),
                ]),
              ]),
            ),
          const SizedBox(height: 14),
          Row(children: [
            stat(items == null ? '–' : '${confirmed.length}', '예약 확정'),
            const SizedBox(width: 8),
            stat(items == null ? '–' : '${upcoming.length}', '다가오는 공연'),
            const SizedBox(width: 8),
            stat(items == null ? '–' : won(paid), '총 결제', small: true),
          ]),
          const SizedBox(height: 14),
          Material(
            shape: RoundedRectangleBorder(side: const BorderSide(color: AppColors.line), borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: const Text('내 예약', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(items == null
                  ? '불러오는 중…'
                  : '예약 ${items!.length}건${upcoming.isNotEmpty ? ' · 다가오는 공연 ${kst(upcoming.first.showStartsAt)}' : ''}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const MyScreen()));
                _load();
              },
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: _logout,
            child: const Text('로그아웃'),
          ),
          const SizedBox(height: 8),
          const Text('계정과 예약은 가입 14일 뒤 자동으로 지워져요.', style: muted),
        ]),
      ),
    );
  }
}
