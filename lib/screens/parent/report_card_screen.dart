import '../../models/models.dart';
import '../../pdf/school_docs.dart';
import '../doc_preview_screen.dart';

/// The mark sheet, drawn like the school's printed one (same as the web admin's).
class ReportCardScreen extends DocPreviewScreen {
  ReportCardScreen({super.key, required Student student})
      : super(title: 'Mark Sheet', fileName: 'Mark-Sheet-${student.name.replaceAll(' ', '-')}.pdf', make: () => buildReportCard(student));
}
