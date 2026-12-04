import 'package:flutter/material.dart';
import '../theme.dart';
import '../api.dart';
import '../widgets.dart';
import 'detail.dart';
import 'login.dart';
import 'profile.dart';

const _cats = [('', '전체'), ('CONCERT', '콘서트'), ('MUSICAL', '뮤지컬'), ('EXHIBITION', '전시'), ('SPORTS', '스포츠')];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  List<Ticket>? popular;
  String? popErr;
  String cat = '';
  final items = <Ticket>[];
  String? cursor;
  int? total;
  bool loadingList = false;
  String? listErr;
  int _gen = 0; // 카테고리를 바꿨을 때 늦게 온 이전 응답 무시

  @override
  void initState() {
    super.initState();
    Session.instance.addListener(_onSession);
    _loadPopular();
    _loadList(reset: true);
  }

  @override
  void dispose() {
    Session.instance.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() => setState(() {});

  Future<void> _loadPopular() async {
    setState(() => popErr = null);
    try {
      final p = await Api.popular();
      if (mounted) setState(() => popular = p);
    } on ApiError catch (e) {
      if (mounted) setState(() => popErr = e.message);
    }
  }

  Future<void> _loadList({bool reset = false}) async {
    final gen = reset ? ++_gen : _gen;
    setState(() {
      loadingList = true;
      listErr = null;
      if (reset) { items.clear(); cursor = null; total = null; }
    });
    try {
      final (list, next, t) = await Api.tickets(cursor: reset ? null : cursor, category: cat);
      if (!mounted || gen != _gen) return;
      setState(() {
        final seen = items.map((e) => e.id).toSet();
        items.addAll(list.where((e) => !seen.contains(e.id)));
        cursor = next;
        total = t;
      });
    } on ApiError catch (e) {
      if (mounted && gen == _gen) setState(() => listErr = e.message);
    } finally {
      if (mounted && gen == _gen) setState(() => loadingList = false);
    }
  }

  void _open(String id) => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(ticketId: id)));

  @override
  Widget build(BuildContext context) {
    final s = Session.instance;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('TICKET', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.text)),
        actions: [
          if (s.loggedIn)
            ProfileButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())))
          else
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              child: const Text('로그인'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async { await Future.wait([_loadPopular(), _loadList(reset: true)]); },
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.pixels > n.metrics.maxScrollExtent - 300 && !loadingList && listErr == null && cursor != null) {
              _loadList();
            }
            return false;
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('지금 인기 있는 티켓', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (popErr != null)
                ErrorBox(popErr!, onRetry: _loadPopular)
              else if (popular == null)
                loading
              else
                SizedBox(
                  height: 280,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: popular!.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final t = popular![i];
                      return InkWell(
                        onTap: () => _open(t.id),
                        child: SizedBox(
                          width: 150,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Poster(url: t.posterUrl, title: t.title, width: 150, height: 206),
                            const SizedBox(height: 8),
                            // 순위는 포스터 밖, 제목 왼쪽 — 포스터 속 글자를 가리지 않게
                            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text((t.rank ?? 0).toString().padLeft(2, '0'),
                                  style: const TextStyle(fontSize: 26, height: 1, fontWeight: FontWeight.w900, color: AppColors.accent, letterSpacing: -1)),
                              const SizedBox(width: 8),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Row(children: [StatusBadge(t.status), const SizedBox(width: 4),
                                  Flexible(child: Text('${won(t.minPrice)}${t.minPrice > 0 ? '~' : ''}', style: muted, maxLines: 1, overflow: TextOverflow.ellipsis))]),
                              ])),
                            ]),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 20),
              Text('전체 티켓 ${total ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final (v, l) in _cats)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(label: Text(l), selected: cat == v, onSelected: (_) {
                        if (cat == v) return;
                        cat = v;
                        _loadList(reset: true);
                      }),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              // 2열 격자 (Figma 01 메인과 같은 구성)
              LayoutBuilder(builder: (context, c) {
                final w = (c.maxWidth - 14) / 2;
                return Wrap(spacing: 14, runSpacing: 20, children: [
                  for (final t in items) SizedBox(width: w, child: _TicketCard(t, onTap: () => _open(t.id))),
                ]);
              }),
              if (loadingList) loading,
              if (listErr != null) ErrorBox(listErr!, onRetry: () => _loadList(reset: items.isEmpty)),
              if (!loadingList && listErr == null && items.isEmpty && total == 0)
                const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('티켓이 없어요.', style: muted))),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  final Ticket t;
  final VoidCallback onTap;
  const _TicketCard(this.t, {required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: t.status == 'ON_SALE' ? 1 : 0.6,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Poster(url: t.posterUrl, title: t.title, width: w, height: w * 220 / 163),
              const SizedBox(height: 8),
              StatusBadge(t.status),
              const SizedBox(height: 4),
              Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35)),
              Text(t.venue, style: muted),
              if (t.nextShowAt != null) Text(kst(t.nextShowAt!), style: muted),
              const SizedBox(height: 2),
              Text('${won(t.minPrice)}${t.minPrice > 0 ? '~' : ''}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.accent)),
            ]);
          }),
        ),
      );
}
