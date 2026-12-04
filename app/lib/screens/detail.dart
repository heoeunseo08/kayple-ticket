import 'package:flutter/material.dart';

import '../theme.dart';

import 'package:uuid/uuid.dart';

import '../api.dart';
import '../widgets.dart';
import 'done.dart';
import 'login.dart';
import 'profile.dart';

class DetailScreen extends StatefulWidget {
  final String ticketId;
  const DetailScreen({super.key, required this.ticketId});
  @override
  State<DetailScreen> createState() => _DetailState();
}

class _DetailState extends State<DetailScreen> {
  TicketDetail? t;
  String? err;
  // 선택 상태는 이 State 에 있고, 로그인 화면은 위에 push 했다가 pop 하므로 돌아와도 그대로 남는다
  String? showId;
  int qty = 1;
  bool submitting = false;
  String? rErr;
  String? _idemSig, _idemKey; // 같은 선택 재시도 → 같은 키 (중복 예약 방지)

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => err = null);
    try {
      final d = await Api.ticket(widget.ticketId);
      if (mounted) setState(() => t = d);
    } on ApiError catch (e) {
      if (mounted)
        setState(
          () => err = e.code == 'TICKET_NOT_FOUND' ? '없는 티켓이에요.' : e.message,
        );
    }
  }

  Show? get show => t?.shows.where((s) => s.id == showId).firstOrNull;
  int get maxQty {
    final s = show;
    final m = t?.maxPerOrder ?? 4;
    return s == null ? m : (s.remaining < m ? s.remaining : m).clamp(1, m);
  }

  Future<void> _reserve() async {
    final s = show, d = t;
    if (s == null || d == null) return;
    if (!Session.instance.loggedIn) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen(reason: true)),
      );
      if (ok != true || !mounted) return;
      setState(() {}); // 로그인 뒤 같은 상세 화면, 같은 선택으로 복귀. 사용자가 확인하고 다시 누른다
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('로그인했어요. 예약을 이어서 진행해 주세요.')));
      return;
    }
    final sig = '${s.id}:$qty';
    if (_idemSig != sig) {
      _idemSig = sig;
      _idemKey = const Uuid().v4();
    }
    setState(() {
      submitting = true;
      rErr = null;
    });
    try {
      final r = await Api.reserve(d.id, s.id, qty, _idemKey!);
      _idemSig = null;
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => DoneScreen(reservation: r)),
      );
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'SESSION_EXPIRED' || e.code == 'UNAUTHORIZED') {
        setState(() => rErr = e.message);
        return;
      }
      if (const [
        'SOLD_OUT',
        'NOT_ENOUGH_SEATS',
        'SHOW_NOT_FOUND',
        'NOT_ON_SALE_YET',
      ].contains(e.code)) {
        _idemSig = null;
        _load();
      }
      setState(
        () => rErr = e.code == 'NOT_ENOUGH_SEATS' && e.data['remaining'] is int
            ? '남은 좌석이 ${e.data['remaining']}석이에요. 매수를 줄여 주세요.'
            : e.message,
      );
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = t;
    if (err != null)
      return Scaffold(
        appBar: AppBar(title: const Text('티켓 상세')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ErrorBox(err!, onRetry: _load),
        ),
      );
    if (d == null)
      return Scaffold(
        appBar: AppBar(title: const Text('티켓 상세')),
        body: loading,
      );
    final s = show;
    if (qty > maxQty) qty = maxQty;
    final canBuy = d.status == 'ON_SALE' && s != null && s.remaining > 0;
    final label = submitting
        ? '예약 중…'
        : d.status == 'SOLD_OUT'
        ? '매진'
        : d.status == 'COMING_SOON'
        ? '오픈 예정'
        : s == null
        ? '회차를 골라 주세요'
        : '예약하기';

    return Scaffold(
      appBar: AppBar(
        title: const Text('티켓 상세'),
        actions: [
          if (Session.instance.loggedIn)
            ProfileButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
                if (mounted) setState(() {}); // 프로필에서 로그아웃했을 수 있음
              },
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            // 포스터는 자르지 않고 가운데 카드로 (Figma 02 상세)
            Container(
              margin: const EdgeInsets.only(
                bottom: 16,
              ), // 화면 끝까지 닿는 띠 (음수 여백은 Flutter가 허용하지 않음)
              padding: const EdgeInsets.symmetric(vertical: 20),
              color: AppColors.raised,
              alignment: Alignment.center,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2E17161A),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Poster(
                  url: d.posterUrl,
                  title: d.title,
                  width: 196,
                  height: 274,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusBadge(d.status),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${d.categoryName} · ${d.venue}',
                          style: muted,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    d.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${won(d.minPrice)}${d.minPrice > 0 ? '~' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  if (d.status == 'COMING_SOON')
                    _Notice(
                      d.saleOpensAt != null
                          ? '${kst(d.saleOpensAt!, year: true)}에 예매가 열려요.'
                          : '곧 예매가 열려요.',
                    ),
                  if (d.status == 'SOLD_OUT') const _Notice('모든 회차가 매진됐어요.'),
                  const _H('회차 선택'),
                  if (d.shows.isEmpty)
                    const Text('예매할 수 있는 회차가 없어요.', style: muted),
                  for (final sh in d.shows)
                    _ShowTile(
                      show: sh,
                      selected: sh.id == showId,
                      enabled: sh.remaining > 0 && d.status == 'ON_SALE',
                      onTap: () => setState(() {
                        showId = sh.id;
                        rErr = null;
                      }),
                    ),
                  const _H('매수'),
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: canBuy && qty > 1
                            ? () => setState(() {
                                qty--;
                                rErr = null;
                              })
                            : null,
                        icon: const Icon(Icons.remove),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '$qty매',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                      IconButton.outlined(
                        onPressed: canBuy && qty < maxQty
                            ? () => setState(() {
                                qty++;
                                rErr = null;
                              })
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                      const SizedBox(width: 12),
                      Text('1회 최대 ${d.maxPerOrder}매', style: muted),
                    ],
                  ),
                  const _H('소개'),
                  Text(d.description, style: const TextStyle(height: 1.6)),
                  const _H('유의사항'),
                  Text(
                    d.notice,
                    style: muted.copyWith(height: 1.6, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color(0x0F17161A),
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (rErr != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    rErr!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('총 결제 금액', style: muted),
                        Text(
                          s == null ? '-' : won(s.price * qty),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: canBuy && !submitting ? _reserve : null,
                    child: Text(label),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    ),
  );
}

class _Notice extends StatelessWidget {
  final String text;
  const _Notice(this.text);
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.soonSoft,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(text, style: const TextStyle(color: AppColors.soon)),
  );
}

class _ShowTile extends StatelessWidget {
  final Show show;
  final bool selected, enabled;
  final VoidCallback onTap;
  const _ShowTile({
    required this.show,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kst(show.startsAt),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.text,
                  ),
                ),
                Text(
                  '${won(show.price)} · ${show.remaining > 0 ? '${show.remaining}석 남음' : '매진'}',
                  style: muted.copyWith(
                    color: selected ? Colors.white : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
