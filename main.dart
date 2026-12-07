import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';
import 'scanner_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PharmacyDb.instance.database;
  runApp(const SaydaliyatiApp());
}

class SaydaliyatiApp extends StatelessWidget {
  const SaydaliyatiApp({super.key});
  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF17483D);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'صيدليتي',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF7F9F8),
        appBarTheme: const AppBarTheme(backgroundColor: green, foregroundColor: Colors.white),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  final pages = const [DashboardPage(), ProductsPage(), SalesPage(), TasksPage()];
  final titles = const ['الرئيسية', 'المخزون', 'المبيعات', 'المهام'];
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: ui.TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: Text('صيدليتي • ${titles[tab]}'), actions: [
        IconButton(tooltip: 'تحديث', onPressed: () => setState(() {}), icon: const Icon(Icons.refresh))
      ]),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'المخزون'),
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'المبيعات'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'المهام'),
        ],
      ),
    ),
  );
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}
class _DashboardPageState extends State<DashboardPage> {
  Future<Map<String, Object?>> load() => PharmacyDb.instance.dashboard();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: load(),
    builder: (context, snap) {
      final d = snap.data ?? {'sales': 0.0, 'invoices': 0, 'products': 0, 'low': 0};
      final money = NumberFormat.currency(locale: 'ar', symbol: 'ج.م', decimalDigits: 2);
      return ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: const Color(0xFF17483D), borderRadius: BorderRadius.circular(18)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('أهلاً بك في صيدليتي 👋', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('ملخص الإدارة • البيانات محفوظة على هذا الجهاز', style: TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2,
          childAspectRatio: 1.45, crossAxisSpacing: 10, mainAxisSpacing: 10,
          children: [
            _metric('مبيعات اليوم', money.format(d['sales']), Icons.payments_outlined),
            _metric('فواتير اليوم', '${d['invoices']}', Icons.receipt_long_outlined),
            _metric('عدد الأصناف', '${d['products']}', Icons.inventory_2_outlined),
            _metric('أصناف منخفضة', '${d['low']}', Icons.warning_amber_outlined),
          ],
        ),
        const SizedBox(height: 14),
        const Card(child: Padding(padding: EdgeInsets.all(14), child: Text(
          'تنبيه: هذه نسخة أولية تعمل محلياً دون إنترنت. مزامنة الجهازين وتسجيل الدخول السحابي تُستكمل بعد إعداد مشروع الخادم وحسابيهما.',
          style: TextStyle(height: 1.5),
        ))),
      ]);
    },
  );
  Widget _metric(String title, String value, IconData icon) => Card(
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Icon(icon, color: const Color(0xFF17483D)), Text(title), Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold))],
    )),
  );
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}
class _ProductsPageState extends State<ProductsPage> {
  Future<List<Map<String, Object?>>> load() => PharmacyDb.instance.products();
  Future<void> addProduct({String? barcode}) async {
    final name = TextEditingController();
    final code = TextEditingController(text: barcode ?? '');
    final qty = TextEditingController(text: '0');
    final price = TextEditingController(text: '0');
    final cost = TextEditingController(text: '0');
    final min = TextEditingController(text: '5');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(title: const Text('إضافة صنف'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الصنف *')),
        const SizedBox(height: 8), TextField(controller: code, decoration: const InputDecoration(labelText: 'الباركود')),
        const SizedBox(height: 8), TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية')),
        const SizedBox(height: 8), TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تكلفة الشراء')),
        const SizedBox(height: 8), TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'سعر البيع')),
        const SizedBox(height: 8), TextField(controller: min, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'حد التنبيه')),
      ])), actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
      ]),
    ));
    if (ok == true && name.text.trim().isNotEmpty) {
      await PharmacyDb.instance.addProduct(name: name.text.trim(), barcode: code.text.trim(), qty: int.tryParse(qty.text) ?? 0,
        cost: double.tryParse(cost.text) ?? 0, price: double.tryParse(price.text) ?? 0, minQty: int.tryParse(min.text) ?? 5);
      if (mounted) setState(() {});
    }
  }
  Future<void> scan() async {
    final code = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScannerPage()));
    if (code != null && mounted) addProduct(barcode: code);
  }
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: load(),
    builder: (context, snap) {
      final items = snap.data ?? [];
      return Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          Expanded(child: FilledButton.icon(onPressed: () => addProduct(), icon: const Icon(Icons.add), label: const Text('إضافة صنف'))),
          const SizedBox(width: 8),
          OutlinedButton.icon(onPressed: scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('مسح باركود')),
        ])),
        Expanded(child: items.isEmpty ? const Center(child: Text('لا توجد أصناف بعد. أضف أول صنف للبدء.')) : ListView.builder(
          itemCount: items.length, itemBuilder: (_, i) {
            final p = items[i];
            final low = (p['quantity'] as int) <= (p['min_quantity'] as int);
            return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
              title: Text('${p['name']}'),
              subtitle: Text('الكمية: ${p['quantity']} • البيع: ${p['sale_price']} ج.م\nالباركود: ${p['barcode'] ?? '-'}'),
              isThreeLine: true,
              trailing: Icon(low ? Icons.warning_amber : Icons.check_circle_outline, color: low ? Colors.orange : Colors.green),
            ));
          },
        )),
      ]);
    },
  );
}

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesPageState();
}
class _SalesPageState extends State<SalesPage> {
  int? selected;
  final qty = TextEditingController(text: '1');
  Future<void> sell(List<Map<String, Object?>> products) async {
    if (selected == null) return;
    final count = int.tryParse(qty.text) ?? 1;
    try {
      await PharmacyDb.instance.createSale(selected!, count);
      if (mounted) {
        setState(() { selected = null; qty.text = '1'; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل الفاتورة محلياً')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: PharmacyDb.instance.products(),
    builder: (context, snap) {
      final products = snap.data ?? [];
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text('تسجيل بيع سريع', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        DropdownButtonFormField<int>(
          value: selected, decoration: const InputDecoration(labelText: 'اختر الصنف'),
          items: products.map((p) => DropdownMenuItem(value: p['id'] as int, child: Text('${p['name']} • ${p['sale_price']} ج.م'))).toList(),
          onChanged: (v) => setState(() => selected = v),
        ),
        const SizedBox(height: 12),
        TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية')),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: selected == null ? null : () => sell(products), icon: const Icon(Icons.check), label: const Text('تأكيد البيع')),
        const SizedBox(height: 12),
        const Text('الإصدار الأول يسجل بيع صنف واحد في الفاتورة التجريبية. سيتم توسيع الفاتورة متعددة الأصناف والخصومات والمرتجعات في مرحلة المبيعات الكاملة.'),
      ]);
    },
  );
}

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});
  @override
  State<TasksPage> createState() => _TasksPageState();
}
class _TasksPageState extends State<TasksPage> {
  final controller = TextEditingController();
  Future<List<Map<String, Object?>>> load() => PharmacyDb.instance.tasks();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: load(),
    builder: (context, snap) {
      final items = snap.data ?? [];
      return Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          Expanded(child: TextField(controller: controller, decoration: const InputDecoration(hintText: 'مهمة جديدة'))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: () async {
            if (controller.text.trim().isNotEmpty) {
              await PharmacyDb.instance.addTask(controller.text.trim()); controller.clear(); setState(() {});
            }
          }, icon: const Icon(Icons.add)),
        ])),
        Expanded(child: ListView(children: items.map((t) => CheckboxListTile(
          value: (t['done'] as int) == 1, title: Text('${t['title']}'),
          onChanged: (v) async { await PharmacyDb.instance.setTaskDone(t['id'] as int, v == true); setState(() {}); },
        )).toList())),
      ]);
    },
  );
}
