import 'package:flutter/material.dart';
import '../../data/api_client.dart';
import '../../data/mock_data.dart';
import '../../data/school_repository.dart';

/// Teacher enters (or corrects) one subject's marks for the whole class in one exam.
class MarksEntryScreen extends StatefulWidget {
  const MarksEntryScreen({super.key});

  @override
  State<MarksEntryScreen> createState() => _MarksEntryScreenState();
}

class _MarksEntryScreenState extends State<MarksEntryScreen> {
  ExamInfo? _exam;
  String? _subject;
  bool _loading = false, _saving = false;
  Map<String, int> _saved = {}; // what the server has
  final Map<String, TextEditingController> _fields = {};
  final Map<String, String> _errors = {};

  int get _full => kFullMarksBySubject[_subject] ?? 100;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _load() async {
    if (_exam == null || _subject == null) return;
    setState(() => _loading = true);
    try {
      final saved = await fetchSubjectMarks(_exam!.id, _subject!);
      for (final c in _fields.values) {
        c.dispose();
      }
      _fields.clear();
      _errors.clear();
      for (final s in kStudents) {
        _fields[s.id] = TextEditingController(text: saved[s.id]?.toString() ?? '');
      }
      if (mounted) setState(() => _saved = saved);
    } catch (e) {
      if (mounted) _toast('Could not load marks: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Entries that differ from what is saved and are valid; invalid ones get an error under the box.
  Map<String, int> _changes() {
    final out = <String, int>{};
    _errors.clear();
    for (final s in kStudents) {
      final text = _fields[s.id]?.text.trim() ?? '';
      if (text.isEmpty) continue;
      final n = int.tryParse(text);
      if (n == null || n < 0 || n > _full) {
        _errors[s.id] = 'Enter 0 to $_full';
        continue;
      }
      if (_saved[s.id] != n) out[s.id] = n;
    }
    return out;
  }

  Future<void> _save() async {
    final changes = _changes();
    if (_errors.isNotEmpty) {
      setState(() {});
      _toast('Fix the marks shown in red first.');
      return;
    }
    if (changes.isEmpty) {
      _toast('Nothing new to save.');
      return;
    }
    setState(() => _saving = true);
    try {
      final failed = await saveSubjectMarks(_exam!.id, _subject!, changes);
      for (final e in changes.entries) {
        if (!failed.containsKey(e.key)) _saved[e.key] = e.value;
      }
      _errors
        ..clear()
        ..addAll(failed);
      _toast(failed.isEmpty ? 'Saved marks for ${changes.length} student${changes.length == 1 ? '' : 's'}.' : '${failed.length} could not be saved - see the red boxes.');
    } on ApiException catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = kSubjects;
    final ready = _exam != null && _subject != null;
    return Scaffold(
      appBar: AppBar(title: Text('Marks entry · $kClassName - $kSection')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                DropdownButtonFormField<ExamInfo>(
                  initialValue: _exam,
                  decoration: const InputDecoration(labelText: 'Exam'),
                  items: [for (final e in kExams) DropdownMenuItem(value: e, child: Text(e.name))],
                  onChanged: (v) {
                    setState(() => _exam = v);
                    _load();
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _subject,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: [for (final s in subjects) DropdownMenuItem(value: s, child: Text(s))],
                  onChanged: (v) {
                    setState(() => _subject = v);
                    _load();
                  },
                ),
                if (ready) Padding(padding: const EdgeInsets.only(top: 8), child: Align(alignment: Alignment.centerLeft, child: Text('Full marks: $_full', style: const TextStyle(fontSize: 12, color: Colors.black54)))),
              ],
            ),
          ),
          Expanded(
            child: !ready
                ? const Center(child: Text('Choose an exam and a subject.', style: TextStyle(color: Colors.black54)))
                : _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: kStudents.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final s = kStudents[i];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Row(
                                children: [
                                  SizedBox(width: 34, child: Text('${s.rollNo}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                  Expanded(child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  SizedBox(
                                    width: 96,
                                    child: TextField(
                                      controller: _fields[s.id],
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.center,
                                      decoration: InputDecoration(isDense: true, hintText: '-', errorText: _errors[s.id], errorMaxLines: 2),
                                      onChanged: (_) => setState(() => _errors.remove(s.id)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: ready
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _saving || _loading ? null : _save,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save marks'),
                ),
              ),
            )
          : null,
    );
  }
}
