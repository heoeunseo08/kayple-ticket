import 'package:flutter/material.dart';
import '../controllers/detail_controller.dart';
import '../models/ticket.dart';
import '../services/session.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'done_view.dart';
import 'login_view.dart';
import 'profile_view.dart';
import 'widgets/common.dart';

/// View: 티켓 상세
class DetailScreen extends StatefulWidget {
  final String ticketId;
  const DetailScreen({super.key, required this.ticketId});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final c = DetailController(widget.ticketId);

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

  Future<void> _reserve() async {
    final outcome = await c.reserve();
    if (!mounted) return;
    switch (outcome) {
      case NeedsLogin():
        final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const LoginScreen(reason: true)));
        if (ok != true || !mounted) return;
        c.refreshSession(); // 같은 상세, 같은 선택으로 복귀. 사용자가 확인하고 다시 누른다
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('로그인했어요. 예약을 이어서 진행해 주세요.')));
      case Reserved(:final reservation):
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DoneScreen(reservation: reservation)));
      case ReserveFailed():
        break; // 사유는 c.reserveError 로 화면 아래에 보임
    }
  }

  Future<void> _openProfile() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
    c.refreshSession(); // 프로필에서 로그아웃했을 수 있음
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.ticket;
        if (c.error != null) {
          return Scaffold(
            appBar: AppBar(title: const Text('티켓 상세')),
            body: Padding(padding: const EdgeInsets.all(16), child: ErrorBox(c.error!, onRetry: c.load)),
          );
        }
        if (d == null) return Scaffold(appBar: AppBar(title: const Text('티켓 상세')), body: loading);
        return Scaffold(
          appBar: AppBar(title: const Text('티켓 상세'), actions: [
            if (Session.instance.loggedIn) ProfileButton(onPressed: _openProfile),
          ]),
          body: RefreshIndicator(
            onRefresh: c.load,
            child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
              _Hero(d),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    StatusBadge(d.status),
                    const SizedBox(width: 6),
                    Flexible(child: Text('${d.categoryName} · ${d.venue}', style: muted, overflow: TextOverflow.ellipsis)),
                  ]),
                  const SizedBox(height: 6),
                  Text(d.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.3)),
                  const SizedBox(height: 4),
                  Text('${won(d.minPrice)}${d.minPrice > 0 ? '~' : ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (d.status == 'COMING_SOON')
                    _Notice(d.saleOpensAt != null ? '${kst(d.saleOpensAt!, year: true)}에 예매가 열려요.' : '곧 예매가 열려요.'),
                  if (d.status == 'SOLD_OUT') const _Notice('모든 회차가 매진됐어요.'),
                  const _H('회차 선택'),
                  if (d.shows.isEmpty) const Text('예매할 수 있는 회차가 없어요.', style: muted),
                  for (final sh in d.shows)
                    _ShowTile(
                      show: sh,
                      selected: sh.id == c.showId,
                      enabled: sh.remaining > 0 && d.onSale,
                      onTap: () => c.selectShow(sh.id),
                    ),
                  const _H('매수'),
                  Row(children: [
                    IconButton.outlined(onPressed: c.canBuy && c.qty > 1 ? c.decrease : null, icon: const Icon(Icons.remove)),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('${c.qty}매', style: const TextStyle(fontSize: 16))),
                    IconButton.outlined(onPressed: c.canBuy && c.qty < c.maxQty ? c.increase : null, icon: const Icon(Icons.add)),
                    const SizedBox(width: 12),
                    Text('1회 최대 ${d.maxPerOrder}매', style: muted),
                  ]),
                  const _H('소개'),
                  Text(d.description, style: const TextStyle(height: 1.6)),
                  const _H('유의사항'),
                  Text(d.notice, style: muted.copyWith(height: 1.6, fontSize: 14)),
                ]),
              ),
            ]),
          ),
          bottomNavigationBar: _CheckoutBar(c, onReserve: _reserve),
        );
      },
    );
  }
}

/// 포스터는 자르지 않고 가운데 카드로 (Figma 02 상세)
class _Hero extends StatelessWidget {
  final TicketDetail d;
  const _Hero(this.d);
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16), // 화면 끝까지 닿는 띠 (음수 여백은 Flutter가 허용하지 않음)
        padding: const EdgeInsets.symmetric(vertical: 20),
        color: AppColors.raised,
        alignment: Alignment.center,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: const [
            BoxShadow(color: Color(0x2E17161A), blurRadius: 24, offset: Offset(0, 10)),
          ]),
          child: Poster(url: d.posterUrl, title: d.title, width: 196, height: 274),
        ),
      );
}

class _CheckoutBar extends StatelessWidget {
  final DetailController c;
  final VoidCallback onReserve;
  const _CheckoutBar(this.c, {required this.onReserve});
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [BoxShadow(color: Color(0x0F17161A), blurRadius: 24, offset: Offset(0, -6))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (c.reserveError != null)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(c.reserveError!, style: const TextStyle(color: AppColors.error))),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  const Text('총 결제 금액', style: muted),
                  Text(c.total == null ? '-' : won(c.total!), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ]),
              ),
              FilledButton(onPressed: c.canBuy && !c.submitting ? onReserve : null, child: Text(c.buttonLabel)),
            ]),
          ]),
        ),
      );
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      );
}

class _Notice extends StatelessWidget {
  final String text;
  const _Notice(this.text);
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.soonSoft, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(color: AppColors.soon)),
      );
}

class _ShowTile extends StatelessWidget {
  final Show show;
  final bool selected, enabled;
  final VoidCallback onTap;
  const _ShowTile({required this.show, required this.selected, required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).colorScheme.primary;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? p : AppColors.surface,
              border: Border.all(color: selected ? p : AppColors.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kst(show.startsAt), style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.text)),
              Text('${won(show.price)} · ${show.remaining > 0 ? '${show.remaining}석 남음' : '매진'}',
                  style: muted.copyWith(color: selected ? Colors.white : AppColors.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}
