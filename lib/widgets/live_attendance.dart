import 'dart:async';
import 'package:flutter/material.dart';
import '../data/school_repository.dart';
import '../models/models.dart';

const _label = {
  'PRESENT': 'Present',
  'LATE': 'Late',
  'ABSENT': 'Absent',
  'LEAVE': 'Leave',
  'HALF_DAY': 'Half day',
  'HOLIDAY': 'Holiday',
  'NONE': 'Not marked yet',
};
const _color = {
  'PRESENT': Color(0xFF2E7D32),
  'LATE': Color(0xFFEF6C00),
  'ABSENT': Color(0xFFC62828),
  'LEAVE': Color(0xFF1565C0),
  'HALF_DAY': Color(0xFF8E24AA),
  'HOLIDAY': Color(0xFF607D8B),
  'NONE': Color(0xFF8A90A2),
};
const _methodLabel = {'RFID': 'Card', 'FACE_SCAN': 'Face scan', 'MANUAL': 'By teacher'};

/// Loads today's attendance now and again every 10 seconds, so a card tap shows up without refreshing (like the web).
class _LivePoller extends StatefulWidget {
  final bool wholeClass;
  final Widget Function(BuildContext, List<LiveEntry>?, String? error, DateTime? updated) builder;
  const _LivePoller({required this.wholeClass, required this.builder});

  @override
  State<_LivePoller> createState() => _LivePollerState();
}

class _LivePollerState extends State<_LivePoller> {
  List<LiveEntry>? _data;
  String? _error;
  DateTime? _updated;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await fetchLiveToday(wholeClass: widget.wholeClass);
      if (mounted) setState(() { _data = d; _error = null; _updated = DateTime.now(); });
    } catch (e) {
      if (mounted) setState(() => _error = '$e'); // keep showing the last good data
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _data, _error, _updated);
}

String _clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

Widget _pill(String status, {double size = 11}) {
  final c = _color[status]!;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
    child: Text(_label[status]!, style: TextStyle(color: c, fontSize: size, fontWeight: FontWeight.w800)),
  );
}

/// Parent: how today looks for my child — status, check-in, check-out.
class LiveTodayCard extends StatelessWidget {
  const LiveTodayCard({super.key});

  @override
  Widget build(BuildContext context) {
    return _LivePoller(
      wholeClass: false,
      builder: (context, data, error, updated) {
        final e = data == null || data.isEmpty ? null : data.first;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  const Expanded(child: Text('Today · Live', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                  if (e != null) _pill(e.status),
                ],
              ),
              const SizedBox(height: 12),
              if (e == null && error != null)
                Text('Could not load: $error', style: const TextStyle(color: Colors.black54, fontSize: 12))
              else if (e == null)
                const SizedBox(height: 20, child: Center(child: LinearProgressIndicator()))
              else
                Row(
                  children: [
                    Expanded(child: _timeBox(Icons.login, 'Check-in', e.checkIn ?? '-')),
                    const SizedBox(width: 10),
                    Expanded(child: _timeBox(Icons.logout, 'Check-out', e.checkOut ?? (e.inSchool ? 'Still in school' : '-'))),
                  ],
                ),
              if (e != null && e.method != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Marked by ${_methodLabel[e.method] ?? e.method}', style: const TextStyle(fontSize: 11, color: Colors.black54))),
              if (updated != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Updated ${_clock(updated)}', style: const TextStyle(fontSize: 10.5, color: Colors.black38))),
            ],
          ),
        );
      },
    );
  }

  Widget _timeBox(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFF4F5FA), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF4F46E5)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.black54)),
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Teacher: today's attendance of the whole class — counts on top, one row per student.
class LiveClassList extends StatefulWidget {
  const LiveClassList({super.key});

  @override
  State<LiveClassList> createState() => _LiveClassListState();
}

class _LiveClassListState extends State<LiveClassList> {
  String? _filter; // a status, or null for everyone

  @override
  Widget build(BuildContext context) {
    return _LivePoller(
      wholeClass: true,
      builder: (context, data, error, updated) {
        if (data == null) {
          return Center(child: error == null ? const CircularProgressIndicator() : Padding(padding: const EdgeInsets.all(24), child: Text('Could not load: $error', textAlign: TextAlign.center)));
        }
        int count(bool Function(LiveEntry) f) => data.where(f).length;
        final tiles = [
          ('Present', count((e) => e.status == 'PRESENT'), _color['PRESENT']!, 'PRESENT'),
          ('Late', count((e) => e.status == 'LATE'), _color['LATE']!, 'LATE'),
          ('Absent', count((e) => e.status == 'ABSENT'), _color['ABSENT']!, 'ABSENT'),
          ('Not marked', count((e) => e.status == 'NONE'), _color['NONE']!, 'NONE'),
        ];
        final shown = _filter == null ? data : data.where((e) => e.status == _filter).toList();
        final inSchool = count((e) => e.inSchool);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  for (final t in tiles) ...[
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _filter = _filter == t.$4 ? null : t.$4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: t.$3.withValues(alpha: _filter == t.$4 ? 0.22 : 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _filter == t.$4 ? t.$3 : Colors.transparent, width: 1.4),
                          ),
                          child: Column(
                            children: [
                              Text('${t.$2}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: t.$3)),
                              Text(t.$1, style: const TextStyle(fontSize: 10.5, color: Colors.black54)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (t != tiles.last) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Text('$inSchool in school now', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  if (updated != null) Text('Updated ${_clock(updated)}', style: const TextStyle(fontSize: 10.5, color: Colors.black38)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: shown.isEmpty
                  ? const Center(child: Text('Nobody here.', style: TextStyle(color: Colors.black54)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final e = shown[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)),
                          child: Row(
                            children: [
                              SizedBox(width: 30, child: Text('${e.rollNo ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w800))),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                    const SizedBox(height: 2),
                                    Text(
                                      e.arrived ? 'In ${e.checkIn ?? '-'} · ${e.checkOut != null ? 'Out ${e.checkOut}' : 'Still in'}${e.method == null ? '' : ' · ${_methodLabel[e.method] ?? e.method}'}' : '-',
                                      style: const TextStyle(fontSize: 11, color: Colors.black54),
                                    ),
                                  ],
                                ),
                              ),
                              _pill(e.status, size: 10.5),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Teacher Home: today's class attendance in one card (counts + who is in school). Tap to open the full Live view.
class LiveClassSummary extends StatelessWidget {
  final VoidCallback? onTap;
  const LiveClassSummary({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return _LivePoller(
      wholeClass: true,
      builder: (context, data, error, updated) {
        int count(bool Function(LiveEntry) f) => data?.where(f).length ?? 0;
        final cells = [
          ('Present', count((e) => e.status == 'PRESENT'), _color['PRESENT']!),
          ('Late', count((e) => e.status == 'LATE'), _color['LATE']!),
          ('Absent', count((e) => e.status == 'ABSENT'), _color['ABSENT']!),
          ('Not marked', count((e) => e.status == 'NONE'), _color['NONE']!),
        ];
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text("Today's attendance · Live", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                    if (data != null) Text('${count((e) => e.inSchool)} in school', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF4F46E5))),
                  ],
                ),
                const SizedBox(height: 12),
                if (data == null && error != null)
                  Text('Could not load: $error', style: const TextStyle(color: Colors.black54, fontSize: 12))
                else if (data == null)
                  const SizedBox(height: 20, child: Center(child: LinearProgressIndicator()))
                else
                  Row(
                    children: [
                      for (final c in cells) ...[
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(color: c.$3.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              children: [
                                Text('${c.$2}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: c.$3)),
                                Text(c.$1, style: const TextStyle(fontSize: 10.5, color: Colors.black54)),
                              ],
                            ),
                          ),
                        ),
                        if (c != cells.last) const SizedBox(width: 8),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
