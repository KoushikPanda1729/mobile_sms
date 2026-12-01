import 'package:flutter/material.dart';

/// The five tabs both apps share (Home, Attendance, Homework, Notices, Profile) as a floating bar:
/// the open tab is a small coloured pill with its name, the others show only their icon.
class AppBottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const AppBottomBar({super.key, required this.index, required this.onChanged});

  static const _tabs = [
    (Icons.home_rounded, 'Home'),
    (Icons.fact_check_rounded, 'Attendance'),
    (Icons.auto_stories_rounded, 'Homework'),
    (Icons.notifications_rounded, 'Notices'),
    (Icons.account_circle_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 20, offset: Offset(0, 6))],
        ),
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                flex: i == index ? 2 : 1,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 44,
                    margin: EdgeInsets.symmetric(horizontal: i == index ? 4 : 0),
                    decoration: BoxDecoration(color: i == index ? primary : Colors.transparent, borderRadius: BorderRadius.circular(22)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_tabs[i].$1, size: 22, color: i == index ? Colors.white : Colors.black38),
                        if (i == index) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(_tabs[i].$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
