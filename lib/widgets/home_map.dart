import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../account/locks.dart';
import '../core/app_prefs.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../screens/episode_screen.dart';
import 'today_cut.dart';
import '../core/embed_env.dart';
import '../services/script_sync.dart';

/// 홈 지도 — Grok UX 시안 03 「길거리 지도형」(사용자 선택 2026-11-02, `data/review/uxui/sian_03.md`).
/// 점토 미니어처 동네 그림(`assets/images/home_map.jpg`, 글자·핀 없음) 위에 장소 핀 8개(= 주제 8개)를 얹는다.
/// 핀을 누르면 그 장소의 편 목록(넓은 화면 = 오른쪽 칸, 폰 = 아래 시트) → 편 = 만화책 읽기형 리더.
/// 끝까지 들은 편은 핀 위 초록 점 개수로 쌓인다 — 동네가 「내 동네」가 되어 가는 느낌.
class MapPlace {
  final String id, name, topic, emoji;
  final double x, y;
  final List<String> episodes; // 저장소키:id
  const MapPlace({required this.id, required this.name, required this.topic, required this.emoji, required this.x, required this.y, required this.episodes});

  factory MapPlace.fromJson(Map<String, dynamic> j) => MapPlace(
        id: j['id'] as String,
        name: j['name'] as String,
        topic: j['topic'] as String,
        emoji: j['emoji'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        episodes: ((j['episodes'] as List?) ?? const []).cast<String>(),
      );

  static Future<List<MapPlace>>? _cache;
  // 서버 원고가 있으면 그것(장소별 편 목록을 새 빌드 없이 바꿈, 2026-11-23)
  static Future<List<MapPlace>> load() => _cache ??= ScriptSync.instance.load('map_places.json').then(
        (raw) => [for (final p in (json.decode(raw)['places'] as List)) MapPlace.fromJson(p as Map<String, dynamic>)],
      );
}

/// 지도 그림 비율(assets/images/home_map.jpg 1168×784).
const double _mapAspect = 1168 / 784;

class HomeMap extends StatefulWidget {
  /// 보여 줄 회화 묶음(저장소 키: new·flirt·r1·r2). null 이면 전부. 회화 레벨 화면이 그 레벨 편만 보이게 쓴다 — 편이 없는 장소는 핀을 숨긴다.
  final Set<String>? repoKeys;
  const HomeMap({super.key, this.repoKeys});
  @override
  State<HomeMap> createState() => _HomeMapState();
}

class _HomeMapState extends State<HomeMap> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return FutureBuilder<List<MapPlace>>(
      future: MapPlace.load(),
      builder: (context, snap) {
        final keys = widget.repoKeys;
        final places = [
          for (final p in snap.data ?? const <MapPlace>[])
            if (keys == null)
              p
            else if (p.episodes.any((e) => keys.contains(e.split(':').first)))
              MapPlace(id: p.id, name: p.name, topic: p.topic, emoji: p.emoji, x: p.x, y: p.y, episodes: [for (final e in p.episodes) if (keys.contains(e.split(':').first)) e]),
        ];
        final sel = places.where((p) => p.id == _selected).firstOrNull ?? (wide && places.isNotEmpty ? places.first : null);
        final map = _MapCanvas(
          places: places,
          selected: sel?.id,
          onTap: (p) {
            setState(() => _selected = p.id);
            if (!wide) _PlaceSheet.show(context, p);
          },
        );
        if (!wide) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            map,
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text('장소를 누르면 그곳의 회화가 펼쳐져요', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            ),
          ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 6, child: map),
          const SizedBox(width: 14),
          Expanded(
            flex: 4,
            child: AspectRatio(
              aspectRatio: 4 / 6 * _mapAspect, // 지도 칸과 높이를 맞춤
              child: sel == null ? const SizedBox.shrink() : _PlacePanel(place: sel),
            ),
          ),
        ]);
      },
    );
  }
}

class _MapCanvas extends StatelessWidget {
  final List<MapPlace> places;
  final String? selected;
  final void Function(MapPlace) onTap;
  final Map<String, int>? doneCount; // 장소별 끝낸 수를 밖에서 줄 때(L0 상황 지도)
  const _MapCanvas({required this.places, required this.selected, required this.onTap, this.doneCount});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _mapAspect,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppTheme.rXl), border: Border.all(color: AppTheme.line), boxShadow: AppTheme.shadow),
        child: LayoutBuilder(builder: (context, c) {
          final pin = (c.maxWidth / 11).clamp(34.0, 64.0);
          return ValueListenableBuilder<Set<String>>(
            valueListenable: AppPrefs.doneEpisodes,
            builder: (context, done, _) => Stack(children: [
              Positioned.fill(
                child: Image.asset('assets/images/home_map.jpg', package: assetPackage, fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [AppTheme.pink, AppTheme.sky, AppTheme.green2])))),
              ),
              for (final p in places)
                Positioned(
                  left: p.x * c.maxWidth - pin / 2,
                  top: p.y * c.maxHeight - pin * 1.25,
                  child: _Pin(place: p, size: pin, on: p.id == selected, done: doneCount?[p.id] ?? p.episodes.where(done.contains).length, onTap: () => onTap(p)),
                ),
            ]),
          );
        }),
      ),
    );
  }
}

/// 같은 동네 그림에 핀만 얹는 지도 — 편 목록 없이 누름만 알려 준다(L0 상황 지도).
class PlaceMap extends StatelessWidget {
  final List<MapPlace> places;
  final Map<String, int> done;
  final void Function(MapPlace) onTap;
  const PlaceMap({super.key, required this.places, required this.done, required this.onTap});
  @override
  Widget build(BuildContext context) => _MapCanvas(places: places, selected: null, onTap: onTap, doneCount: done);
}

class _Pin extends StatelessWidget {
  final MapPlace place;
  final double size;
  final bool on;
  final int done;
  final VoidCallback onTap;
  const _Pin({required this.place, required this.size, required this.on, required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = on ? AppTheme.accent : AppTheme.ink;
    return Semantics(
      button: true,
      label: '${place.name} · ${place.topic}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: on ? 1.12 : 1,
          duration: const Duration(milliseconds: 200),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.paper,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: on ? 3 : 2),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Text(place.emoji, style: TextStyle(fontSize: size * 0.46)),
              ),
              if (done > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: AppTheme.langVi, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)),
                    child: Text('$done', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
            ]),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppTheme.paper.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
              child: Text(place.name, style: TextStyle(fontSize: (size * 0.24).clamp(10.0, 13.0), fontWeight: FontWeight.w800, color: color)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 장소의 편 목록 — 저장소별로 읽어 `키:id` 순서대로.
Future<List<(DialogueRepository, Dialogue)>> _episodesOf(MapPlace p) async {
  final out = <(DialogueRepository, Dialogue)>[];
  for (final e in p.episodes) {
    final parts = e.split(':');
    final repo = DialogueRepository.byKey(parts[0]);
    final id = parts.length > 1 ? parts[1] : '';
    if (repo == null || id.isEmpty) continue;
    final list = await repo.load();
    final d = list.where((x) => x.ref == id).firstOrNull;
    if (d != null) out.add((repo, d));
  }
  return out;
}

class _PlacePanel extends StatelessWidget {
  final MapPlace place;
  final bool sheet;
  const _PlacePanel({required this.place, this.sheet = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: sheet ? null : BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(AppTheme.rXl), border: Border.all(color: AppTheme.line), boxShadow: AppTheme.shadow),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: ValueListenableBuilder<Dialect>(
        valueListenable: AppPrefs.dialectNotifier,
        builder: (context, _, _) => FutureBuilder<List<(DialogueRepository, Dialogue)>>(
          key: ValueKey('${place.id}:${AppPrefs.regionKey}'),
          future: _episodesOf(place),
          builder: (context, snap) {
            final eps = snap.data;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(place.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(place.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.ink)),
                    Text('주제 · ${place.topic} · ${eps?.length ?? place.episodes.length}편 · ${AppPrefs.label}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppTheme.line),
              Expanded(
                child: eps == null
                    ? const Center(child: CircularProgressIndicator())
                    : ValueListenableBuilder<Set<String>>(
                        valueListenable: AppPrefs.doneEpisodes,
                        builder: (context, done, _) => ListView.separated(
                          padding: const EdgeInsets.only(top: 8),
                          itemCount: eps.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (context, i) {
                            final (repo, d) = eps[i];
                            final isDone = done.contains('${repo.key}:${d.ref}');
                            return Material(
                              color: AppTheme.card,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  if (sheet) Navigator.pop(context);
                                  Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
                                      builder: (_) => EpisodeScreen(dialogue: d, repository: repo, emoji: TodayCut.emojiOf(repo))));
                                },
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                                  child: Row(children: [
                                    Text(TodayCut.emojiOf(repo), style: const TextStyle(fontSize: 18)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                                        Text(d.lines.first.vi, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppTheme.ink2)),
                                        Text('${repo.label} · ${d.lines.length}줄', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                                      ]),
                                    ),
                                    Icon(Locks.episode(repo, d) ? Icons.lock_rounded : isDone ? Icons.check_circle_rounded : Icons.chevron_right_rounded, color: isDone ? AppTheme.langVi : AppTheme.muted),
                                  ]),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _PlaceSheet {
  static Future<void> show(BuildContext context, MapPlace p) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: AppTheme.paper,
        builder: (_) => SizedBox(height: MediaQuery.sizeOf(context).height * 0.62, child: _PlacePanel(place: p, sheet: true)),
      );
}
