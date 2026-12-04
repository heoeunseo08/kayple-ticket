import 'package:flutter/material.dart';
import '../controllers/home_controller.dart';
import '../models/ticket.dart';
import '../services/session.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'detail_view.dart';
import 'login_view.dart';
import 'profile_view.dart';
import 'widgets/common.dart';

/// View: 메인
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final c = HomeController();

  @override
  void initState() {
    super.initState();
    c.start();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _open(String id) => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(ticketId: id)));

  @override
  Widget build(BuildContext context) {
    // 로그인 상태(오른쪽 위 버튼)와 목록 상태가 바뀔 때마다 다시 그린다
    return ListenableBuilder(
      listenable: Listenable.merge([c, Session.instance]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          centerTitle: false,
          title: const Text('TICKET', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.text)),
          actions: [
            if (Session.instance.loggedIn)
              ProfileButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())))
            else
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('로그인'),
              ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: c.start,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.pixels > n.metrics.maxScrollExtent - 300) c.loadMoreIfNeeded();
              return false;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('지금 인기 있는 티켓', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (c.popularError != null)
                  ErrorBox(c.popularError!, onRetry: c.loadPopular)
                else if (c.popular == null)
                  loading
                else
                  SizedBox(
                    height: 280,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: c.popular!.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _PopularCard(c.popular![i], onTap: () => _open(c.popular![i].id)),
                    ),
                  ),
                const SizedBox(height: 20),
                Text('전체 티켓 ${c.total ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final (v, l) in HomeController.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(label: Text(l), selected: c.category == v, onSelected: (_) => c.selectCategory(v)),
                      ),
                  ]),
                ),
                const SizedBox(height: 8),
                // 2열 격자 (Figma 01 메인과 같은 구성)
                LayoutBuilder(builder: (context, box) {
                  final w = (box.maxWidth - 14) / 2;
                  return Wrap(spacing: 14, runSpacing: 20, children: [
                    for (final t in c.items) SizedBox(width: w, child: _TicketCard(t, onTap: () => _open(t.id))),
                  ]);
                }),
                if (c.loadingList) loading,
                if (c.listError != null) ErrorBox(c.listError!, onRetry: c.retryList),
                if (c.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('티켓이 없어요.', style: muted))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PopularCard extends StatelessWidget {
  final Ticket t;
  final VoidCallback onTap;
  const _PopularCard(this.t, {required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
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
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Row(children: [
                    StatusBadge(t.status),
                    const SizedBox(width: 4),
                    Flexible(child: Text('${won(t.minPrice)}${t.minPrice > 0 ? '~' : ''}', style: muted, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                ]),
              ),
            ]),
          ]),
        ),
      );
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
          opacity: t.onSale ? 1 : 0.6,
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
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
