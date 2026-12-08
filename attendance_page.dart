import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  Future<void> _addStaff() async {
    final name = TextEditingController();
    final rate = TextEditingController(text: '0');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة موظف'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الموظف')),
              const SizedBox(height: 8),
              TextField(
                controller: rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'سعر الساعة بالجنيه'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await PharmacyDb.instance.addStaff(
        name: name.text.trim(),
        hourlyRate: double.tryParse(rate.text) ?? 0,
      );
      if (mounted) setState(() {});
    }
    name.dispose();
    rate.dispose();
  }

  Future<void> _record(Map<String, Object?> person) async {
    String status = 'present';
    TimeOfDay? start;
    TimeOfDay? end;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => Directionality(
          textDirection: ui.TextDirection.rtl,
          child: AlertDialog(
            title: Text('تسجيل دوام ${person['name']}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'الحالة'),
                  items: const [
                    DropdownMenuItem(value: 'present', child: Text('حضور')),
                    DropdownMenuItem(value: 'absent', child: Text('غياب')),
                    DropdownMenuItem(value: 'leave', child: Text('إجازة')),
                  ],
                  onChanged: (value) => refresh(() => status = value ?? 'present'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final picked = await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
                    if (picked != null) refresh(() => start = picked);
                  },
                  child: Text(start == null ? 'تحديد وقت الحضور' : 'الحضور: ${start!.format(ctx)}'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final picked = await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
                    if (picked != null) refresh(() => end = picked);
                  },
                  child: Text(end == null ? 'تحديد وقت الانصراف' : 'الانصراف: ${end!.format(ctx)}'),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
            ],
          ),
        ),
      ),
    );

    if (ok == true) {
      var minutes = 0;
      if (status == 'present' && start != null && end != null) {
        final from = start!.hour * 60 + start!.minute;
        var to = end!.hour * 60 + end!.minute;
        if (to < from) to += 24 * 60;
        minutes = to - from;
      }
      await PharmacyDb.instance.saveAttendance(
        staffId: person['id'] as int,
        date: today,
        status: status,
        checkIn: start == null ? null : '${start!.hour.toString().padLeft(2, '0')}:${start!.minute.toString().padLeft(2, '0')}',
        checkOut: end == null ? null : '${end!.hour.toString().padLeft(2, '0')}:${end!.minute.toString().padLeft(2, '0')}',
        workedMinutes: minutes,
      );
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<List<Map<String, Object?>>>>(
      future: Future.wait([
        PharmacyDb.instance.staff(),
        PharmacyDb.instance.attendanceForMonth(DateTime.now().year, DateTime.now().month),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('تعذر تحميل بيانات الموظفين: ${snapshot.error}'));
        }
        final people = snapshot.data![0];
        final records = snapshot.data![1];
        final totals = <int, int>{};
        for (final record in records) {
          final id = record['staff_id'] as int;
          totals[id] = (totals[id] ?? 0) + (record['worked_minutes'] as int);
        }
        final money = NumberFormat.currency(locale: 'ar', symbol: 'ج.م', decimalDigits: 2);

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('الحضور والانصراف والمرتبات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                FilledButton.icon(
                  onPressed: _addStaff,
                  icon: const Icon(Icons.person_add),
                  label: const Text('موظف'),
                ),
              ],
            ),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text('المرتب = (إجمالي ساعات العمل × سعر الساعة) ÷ 26'),
              ),
            ),
            if (people.isEmpty) const Text('أضف الموظفين لبدء تسجيل الحضور والغياب.'),
            ...people.map((person) {
              final id = person['id'] as int;
              final hours = (totals[id] ?? 0) / 60;
              final rate = (person['hourly_rate'] as num).toDouble();
              final salary = hours * rate / 26;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${person['name']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      Text('سعر الساعة: ${money.format(rate)}'),
                      Text('إجمالي ساعات الشهر: ${hours.toStringAsFixed(2)}'),
                      Text('المرتب المحسوب: ${money.format(salary)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.tonal(
                          onPressed: () => _record(person),
                          child: const Text('تسجيل حضور / غياب اليوم'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
