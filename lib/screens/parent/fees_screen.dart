import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../pdf/pdf_docs.dart';
import '../../models/models.dart';

const _statusColors = {
  'Paid': Color(0xFF2E7D32),
  'Due': Color(0xFFEF6C00),
  'Overdue': Color(0xFFC62828),
  'Partial': Color(0xFF1565C0),
};

Color _statusColor(String status) => _statusColors[status] ?? Colors.black54;

class FeesScreen extends StatelessWidget {
  const FeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final records = kFeeRecords;
    final totalPaid = records.fold<int>(0, (sum, r) => sum + r.paid);
    final totalDue = records.fold<int>(0, (sum, r) => sum + r.due);

    return Scaffold(
      appBar: AppBar(title: const Text('Fees')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _FeeStat(label: 'Total Paid', value: totalPaid, color: const Color(0xFF2E7D32))),
              const SizedBox(width: 12),
              Expanded(child: _FeeStat(label: 'Total Due', value: totalDue, color: const Color(0xFFC62828))),
            ],
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Pay at the school office — this app shows fee status only.', style: TextStyle(fontSize: 11, color: Colors.black45, fontStyle: FontStyle.italic)),
          ),
          const SizedBox(height: 8),
          for (final r in records) ...[
            _FeeCard(record: r),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _FeeStat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _FeeStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('₹ $value', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }
}

class _FeeCard extends StatelessWidget {
  final FeeRecord record;
  const _FeeCard({required this.record});

  void _openDetails(BuildContext context) {
    final color = _statusColor(record.status);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: DraggableScrollableSheet(
          initialChildSize: 0.55,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(child: Text(record.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                    child: Text(record.status, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Due ${record.dueDate}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    for (var i = 0; i < record.items.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black12))),
                        child: Row(
                          children: [
                            Expanded(child: Text(record.items[i].feeHead, style: const TextStyle(fontSize: 13))),
                            Text('₹ ${record.items[i].amount}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(color: const Color(0xFFF0F1EE), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12))),
                      child: Row(
                        children: [
                          const Expanded(child: Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                          Text('₹ ${record.amount}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _detailStat('Paid', record.paid, Colors.green)),
                  const SizedBox(width: 10),
                  Expanded(child: _detailStat('Due', record.due, Colors.redAccent)),
                ],
              ),
              if (record.discount > 0) ...[
                const SizedBox(height: 10),
                Text('Discount given: ₹ ${record.discount}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
              const SizedBox(height: 18),
              const Text('Payments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              if (record.payments.isEmpty)
                const Text('No payment received yet.', style: TextStyle(fontSize: 12, color: Colors.black54))
              else
                for (final p in record.payments)
                  _PaymentRow(record: record, payment: p),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(10)),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.black54),
                    SizedBox(width: 8),
                    Expanded(child: Text('Payments are collected at the school office. This app only shows the current status.', style: TextStyle(fontSize: 12, color: Colors.black54))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailStat(String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: Column(
        children: [
          Text('₹ $value', style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(record.status);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE4E7EF))),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openDetails(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(record.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: Text(record.status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(record.items.map((i) => i.feeHead).join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.black54)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('₹ ${record.amount}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 8),
                  const Icon(Icons.calendar_today_outlined, size: 11, color: Colors.black45),
                  const SizedBox(width: 4),
                  Text('Due ${record.dueDate}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentRow extends StatefulWidget {
  final FeeRecord record;
  final FeePayment payment;
  const _PaymentRow({required this.record, required this.payment});

  @override
  State<_PaymentRow> createState() => _PaymentRowState();
}

class _PaymentRowState extends State<_PaymentRow> {
  bool _busy = false;

  Future<void> _receipt() async {
    setState(() => _busy = true);
    try {
      await shareFeeReceipt(widget.record, widget.payment, kMyChild);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not make the receipt: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payment;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('₹ ${p.amount} · ${p.mode}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text('${p.paidOn} · Receipt ${p.receiptNo}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ],
            ),
          ),
          _busy
              ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
              : IconButton(tooltip: 'Download receipt', onPressed: _receipt, icon: const Icon(Icons.download_outlined)),
        ],
      ),
    );
  }
}
