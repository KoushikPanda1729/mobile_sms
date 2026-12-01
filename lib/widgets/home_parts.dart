import 'package:flutter/material.dart';

// Building blocks for the Home pages, in the same look as the web admin dashboard:
// a dark indigo-to-teal welcome banner, four gradient stat cards, then white rounded cards.

const hairline = Color(0xFFE4E7EF);
const inkMuted = Color(0xFF6B7285);

/// A white rounded card with a hairline border and a very soft shadow.
BoxDecoration flatCard({double radius = 16}) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: hairline),
      boxShadow: const [BoxShadow(color: Color(0x0D1B2133), blurRadius: 10, offset: Offset(0, 3))],
    );

// The web dashboard's stat colours: violet, emerald, rose, sky (and amber, teal).
const _tones = [
  (Color(0xFF8A6BFF), Color(0xFF5A3FE0), Color(0x8C6848E8)),
  (Color(0xFF34D399), Color(0xFF0F9D63), Color(0x800F9D63)),
  (Color(0xFFFF7D9A), Color(0xFFE0356A), Color(0x80E0356A)),
  (Color(0xFF4FB0FF), Color(0xFF2F64E6), Color(0x802F64E6)),
  (Color(0xFFFFC247), Color(0xFFF08A1C), Color(0x80F08A1C)),
  (Color(0xFF2DD4C0), Color(0xFF0E8F93), Color(0x800E8F93)),
];

/// One gradient number card: icon in a glassy box, big value, label.
class StatTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final int tone;
  final VoidCallback? onTap;
  const StatTile({super.key, required this.icon, required this.label, required this.value, this.tone = 0, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = _tones[tone % _tones.length];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.$1, t.$2]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: t.$3.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 8), spreadRadius: -6)],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(top: -30, right: -30, child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.15)))),
          Positioned(bottom: -38, right: -8, child: Container(width: 84, height: 84, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)))),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withValues(alpha: 0.3))),
                      child: Icon(icon, color: Colors.white, size: 21),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22, height: 1))),
                          const SizedBox(height: 5),
                          Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 12, fontWeight: FontWeight.w500, height: 1.15)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A stat card for [homeBanner]. [tone] picks the colour: 0 violet, 1 emerald, 2 rose, 3 sky, 4 amber, 5 teal.
Widget bannerStat(IconData icon, String label, String value, {int tone = 0, VoidCallback? onTap}) => StatTile(icon: icon, label: label, value: value, tone: tone, onTap: onTap);

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// The welcome banner (dark indigo to teal, soft glows) with the stat cards under it.
Widget homeBanner(BuildContext context, {required String initials, required String hello, required String name, required List<String> chips, required List<Widget> stats}) {
  final now = DateTime.now();
  final greeting = now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';
  Widget pill(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.2))),
        child: child,
      );
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Column(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xFF1E1B4B), Color(0xFF3730A3), Color(0xFF6D28D9), Color(0xFF0D9488)], stops: [0, 0.38, 0.7, 1]),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: const Color(0xFF312E81).withValues(alpha: 0.5), blurRadius: 28, offset: const Offset(0, 14), spreadRadius: -12)],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(top: -80, left: -50, child: Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF38BDF8).withValues(alpha: 0.22)))),
              Positioned(bottom: -90, right: -60, child: Container(width: 210, height: 210, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF6EE7B7).withValues(alpha: 0.18)))),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFCD34D), Color(0xFFF97316)]),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                        boxShadow: [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))],
                      ),
                      child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 19)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(hello.toUpperCase(), style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                          const SizedBox(height: 2),
                          Text('$greeting 👋', style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 14, fontWeight: FontWeight.w600)),
                          ShaderMask(
                            shaderCallback: (r) => const LinearGradient(colors: [Color(0xFFFDE68A), Color(0xFFFDBA74)]).createShader(r),
                            child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24, height: 1.2)),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              pill(Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.calendar_today_rounded, size: 13, color: Color(0xFF7DD3FC)),
                                const SizedBox(width: 6),
                                Text('${_weekdays[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]} ${now.year}', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
                              ])),
                              for (final c in chips) pill(Text(c, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 12) / 2;
            return Wrap(spacing: 12, runSpacing: 12, children: [for (final s in stats) SizedBox(width: w, child: s)]);
          },
        ),
      ],
    ),
  );
}

/// A shortcut: an icon in a soft indigo square and its name.
Widget quickAction(IconData icon, String label, Color color, VoidCallback onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: const Color(0xFF4F46E5).withValues(alpha: 0.09), borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: const Color(0xFF4F46E5), size: 24),
            ),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );

Widget sectionHeader(String title, {String? trailing, VoidCallback? onTap}) => Row(
      children: [
        Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
        if (trailing != null) InkWell(onTap: onTap, child: Text(trailing, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF4F46E5)))),
      ],
    );

/// A white row card: a soft indigo icon square, a title with a line under it, a small note on the right.
Widget infoRow(IconData icon, Color color, String title, String subtitle, {String? trailing}) => Container(
      padding: const EdgeInsets.all(12),
      decoration: flatCard(),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: const Color(0xFF4F46E5).withValues(alpha: 0.09), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: const Color(0xFF4F46E5), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                if (subtitle.isNotEmpty) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: inkMuted, fontSize: 12.5)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), Text(trailing, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: inkMuted))],
        ],
      ),
    );
