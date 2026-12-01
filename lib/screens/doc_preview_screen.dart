import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Shows a school document (mark sheet, admit card) exactly as it prints: the same PDF that "Share" sends.
class DocPreviewScreen extends StatelessWidget {
  final String title;
  final String fileName;
  final Future<pw.Document> Function() make;
  const DocPreviewScreen({super.key, required this.title, required this.fileName, required this.make});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Share or save PDF',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () async {
              try {
                await Printing.sharePdf(bytes: await (await make()).save(), filename: fileName);
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not share: $e')));
              }
            },
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) async => (await make()).save(),
        useActions: false,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        allowPrinting: false,
        allowSharing: false,
        maxPageWidth: 760,
        padding: const EdgeInsets.all(12),
        scrollViewDecoration: const BoxDecoration(color: Color(0xFFEDEEF3)),
        loadingWidget: const CircularProgressIndicator(),
      ),
    );
  }
}
