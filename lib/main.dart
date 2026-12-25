import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const GradesApp());
}

class GradesApp extends StatelessWidget {
  const GradesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'حاسبة الدرجات',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: GradesHomePage(),
      ),
    );
  }
}

class GradeEntry {
  final String name;
  final List<double> grades;

  const GradeEntry({required this.name, required this.grades});
}

class GradesHomePage extends StatefulWidget {
  const GradesHomePage({super.key});

  @override
  State<GradesHomePage> createState() => _GradesHomePageState();
}

class _GradesHomePageState extends State<GradesHomePage> {
  final _nameController = TextEditingController();
  final _gradesController = TextEditingController();
  final _gradesFocus = FocusNode();

  int _mode = 12;
  bool _divideByActual = false;
  int _autoCounter = 1;
  final List<GradeEntry> _entries = [];

  @override
  void dispose() {
    _nameController.dispose();
    _gradesController.dispose();
    _gradesFocus.dispose();
    super.dispose();
  }

  List<double>? _parseGrades(String raw) {
    final normalized = raw
        .replaceAll('،', ',')
        .replaceAll('\t', ' ')
        .replaceAll(',', ' ');
    final parts = normalized.split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
    if (parts.isEmpty) return null;

    final values = <double>[];
    for (final p in parts) {
      final n = double.tryParse(p);
      if (n == null) return null;
      values.add(n);
    }
    return values;
  }

  double _total(List<double> grades) =>
      grades.fold(0.0, (sum, value) => sum + value);

  double _average(List<double> grades) {
    if (grades.isEmpty) return 0.0;
    final total = _total(grades);
    final divisor = _divideByActual ? grades.length.toDouble() : _mode.toDouble();
    return total / divisor;
  }

  void _calculateAndAdd() {
    final grades = _parseGrades(_gradesController.text.trim());
    if (grades == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل أرقاماً صحيحة أولاً.')),
      );
      _gradesFocus.requestFocus();
      return;
    }

    final typedName = _nameController.text.trim();
    final name = typedName.isEmpty ? 'طالب ${_autoCounter++}' : typedName;

    setState(() {
      _entries.insert(0, GradeEntry(name: name, grades: grades));
      _nameController.clear();
      _gradesController.clear();
    });
    _gradesFocus.requestFocus();
  }

  Future<void> _copyAll() async {
    if (_entries.isEmpty) return;
    final buffer = StringBuffer('الاسم\tالعدد\tالمجموع\tالمتوسط\n');
    for (final e in _entries.reversed) {
      final total = _total(e.grades).toStringAsFixed(2);
      final avg = _average(e.grades).toStringAsFixed(2);
      buffer.writeln('${e.name}\t${e.grades.length}\t$total\t$avg');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ النتائج إلى الحافظة.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _entries.isNotEmpty ? _entries.first : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('حاسبة الدرجات السريعة'),
        actions: [
          IconButton(
            onPressed: _entries.isEmpty ? null : _copyAll,
            tooltip: 'نسخ النتائج',
            icon: const Icon(Icons.copy),
          ),
          IconButton(
            onPressed: _entries.isEmpty
                ? null
                : () => setState(() {
                      _entries.clear();
                      _autoCounter = 1;
                    }),
            tooltip: 'مسح الكل',
            icon: const Icon(Icons.delete_sweep),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 12, label: Text('على 12')),
                    ButtonSegment(value: 14, label: Text('على 14')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (set) => setState(() => _mode = set.first),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilterChip(
                    label: const Text('قسمة على العدد الفعلي'),
                    selected: _divideByActual,
                    onSelected: (v) => setState(() => _divideByActual = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 115,
                  child: TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'الاسم (اختياري)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _calculateAndAdd(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _gradesController,
                    focusNode: _gradesFocus,
                    autofocus: true,
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(
                      labelText: 'الدرجات (مثال: 18 19 20)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _calculateAndAdd(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _calculateAndAdd,
                  child: const Text('احسب'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (latest != null)
              Card(
                child: ListTile(
                  title: Text('آخر نتيجة: ${latest.name}'),
                  subtitle: Text(
                    'المجموع: ${_total(latest.grades).toStringAsFixed(2)}  |  '
                    'المتوسط: ${_average(latest.grades).toStringAsFixed(2)}  |  '
                    'العدد: ${latest.grades.length}',
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: _entries.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final e = _entries[index];
                  return ListTile(
                    title: Text(e.name),
                    subtitle: Text('عدد الدرجات: ${e.grades.length}'),
                    trailing: Text(
                      'مجموع ${_total(e.grades).toStringAsFixed(2)} • '
                      'متوسط ${_average(e.grades).toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
