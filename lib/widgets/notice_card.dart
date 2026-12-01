import 'package:flutter/material.dart';
import '../models/models.dart';

const kNoticeCardStyles = [
  (bg: Color(0xFFDCEDC8), iconBg: Color(0xFFAED581)),
  (bg: Color(0xFFBBDEFB), iconBg: Color(0xFF64B5F6)),
  (bg: Color(0xFFF8BBD0), iconBg: Color(0xFFF06292)),
  (bg: Color(0xFFFFE0B2), iconBg: Color(0xFFFFB74D)),
];

/// Renders [notices] as a 2-column masonry grid of pastel photo cards.
List<Widget> buildNoticeMasonryColumns(List<Notice> notices, {void Function(Notice)? onDelete}) {
  final left = <Widget>[];
  final right = <Widget>[];
  for (var i = 0; i < notices.length; i++) {
    final card = NoticeCard(notice: notices[i], style: kNoticeCardStyles[i % kNoticeCardStyles.length], onDelete: onDelete);
    (i.isEven ? left : right).add(Padding(padding: const EdgeInsets.only(bottom: 12), child: card));
  }
  return [
    Expanded(child: Column(children: left)),
    const SizedBox(width: 12),
    Expanded(child: Column(children: right)),
  ];
}

class NoticeCard extends StatelessWidget {
  final Notice notice;
  final ({Color bg, Color iconBg}) style;
  final void Function(Notice)? onDelete;
  const NoticeCard({super.key, required this.notice, required this.style, this.onDelete});

  void _openDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: DraggableScrollableSheet(
          initialChildSize: 0.5,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    Image.asset('assets/notice_banner.jpg', height: 130, width: double.infinity, fit: BoxFit.cover),
                    Container(height: 130, color: style.iconBg.withValues(alpha: 0.18)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Text(notice.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
                  if (onDelete != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () {
                        Navigator.of(context).pop();
                        onDelete!(notice);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 13, color: Colors.black45),
                  const SizedBox(width: 6),
                  Text(notice.date, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
              const SizedBox(height: 16),
              Text(notice.message, style: const TextStyle(fontSize: 14, height: 1.5)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openDetails(context),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: style.bg, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 64,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/notice_banner.jpg', fit: BoxFit.cover),
                    Container(color: style.iconBg.withValues(alpha: 0.18)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(notice.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.25)),
            const SizedBox(height: 6),
            Text(
              notice.message,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.black54, height: 1.3),
            ),
            const SizedBox(height: 8),
            Text(notice.date, style: const TextStyle(fontSize: 10, color: Colors.black45, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
