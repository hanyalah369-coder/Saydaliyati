import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'db.dart';
import 'scanner_page.dart';
import 'attendance_page.dart';
import 'shift_page.dart';

const _secureStore = FlutterSecureStorage();
const _brandGreen = Color(0xFF17483D);
const _brandMint = Color(0xFFE8F3EF);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await PharmacyDb.instance.database;
  runApp(const SaydaliyatiApp());
}

class SaydaliyatiApp extends StatelessWidget {
  const SaydaliyatiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'صيدليتي',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: _brandGreen),
      scaffoldBackgroundColor: const Color(0xFFF5F8F6),
      appBarTheme: const AppBarTheme(backgroundColor: _brandGreen, foregroundColor: Colors.white),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    ),
    home: const WelcomePage(),
  );
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: ui.TextDirection.rtl,
    child: Scaffold(
      body: Stack(children: [
        Positioned(top: -95, left: -65, child: Container(width: 250, height: 250, decoration: const BoxDecoration(color: _brandMint, shape: BoxShape.circle))),
        Positioned(bottom: -100, right: -70, child: Container(width: 270, height: 270, decoration: const BoxDecoration(color: _brandMint, shape: BoxShape.circle))),
        SafeArea(child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 112, height: 112,
              decoration: BoxDecoration(color: _brandGreen, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: _brandGreen.withOpacity(.18), blurRadius: 25, offset: const Offset(0, 12))]),
              child: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 62),
            ),
            const SizedBox(height: 22),
            const Text('صيدليتي', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: _brandGreen)),
            const SizedBox(height: 8),
            const Text('إدارة صيدليتك… بثقة واحتراف', style: TextStyle(fontSize: 16, color: Color(0xFF61746C))),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE1EBE5))),
              child: const Column(children: [
                Icon(Icons.local_pharmacy_rounded, color: _brandGreen, size: 34),
                SizedBox(height: 12),
                Text('كل تفاصيل صيدليتك في مكان واحد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('المخزون • المبيعات • متابعة التشغيل', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF718078), height: 1.6)),
              ]),
            ),
            const SizedBox(height: 28),
            SizedBox(width: double.infinity, height: 56, child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _brandGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage())),
              icon: const Icon(Icons.lock_outline),
              label: const Text('دخول الإدارة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            )),
            const SizedBox(height: 14),
            const Text('منطقة الإدارة محمية بتسجيل الدخول', style: TextStyle(color: Color(0xFF718078), fontSize: 12)),
            const SizedBox(height: 28),
            const Divider(indent: 70, endIndent: 70, color: Color(0xFFDCE8E1)),
            const SizedBox(height: 10),
            const Text('هاني إبراهيم احمد', style: TextStyle(color: _brandGreen, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: .2)),
            const SizedBox(height: 4),
            const Text('إدارة وتطوير', style: TextStyle(color: Color(0xFF87958E), fontSize: 11)),
          ]),
        ))),
      ]),
    ),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final username = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool setup = false;
  bool loading = true;
  bool obscure = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _checkAccount();
  }

  Future<void> _checkAccount() async {
    final saved = await _secureStore.read(key: 'owner_username');
    if (!mounted) return;
    setState(() { setup = saved == null; loading = false; });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final u = username.text.trim();
    final p = password.text;
    if (u.isEmpty || p.isEmpty) {
      setState(() => error = 'اكتب اسم المستخدم وكلمة المرور');
      return;
    }
    if (setup) {
      if (p.length < 8) {
        setState(() => error = 'كلمة المرور لازم تكون 8 أحرف أو أرقام على الأقل');
        return;
      }
      if (p != confirm.text) {
        setState(() => error = 'تأكيد كلمة المرور غير مطابق');
        return;
      }
      await _secureStore.write(key: 'owner_username', value: u);
      await _secureStore.write(key: 'owner_password', value: p);
    } else {
      final savedUser = await _secureStore.read(key: 'owner_username');
      final savedPass = await _secureStore.read(key: 'owner_password');
      if (u != savedUser || p != savedPass) {
        setState(() => error = 'اسم المستخدم أو كلمة المرور غير صحيحة');
        return;
      }
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomePage()), (_) => false);
  }

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: ui.TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: Text(setup ? 'إنشاء حساب المدير' : 'تسجيل الدخول')),
      body: loading ? const Center(child: CircularProgressIndicator()) : Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(children: [
          Container(width: 76, height: 76, decoration: BoxDecoration(color: _brandMint, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.admin_panel_settings_rounded, color: _brandGreen, size: 42)),
          const SizedBox(height: 18),
          Text(setup ? 'أهلاً بك… لنجهز حساب المدير' : 'مرحباً بعودتك', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(setup ? 'أنشئ بيانات الدخول الخاصة بمدير الصيدلية. ستحتاجها في كل مرة تفتح فيها الإدارة.' : 'سجّل الدخول لفتح لوحة إدارة الصيدلية.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF718078), height: 1.5)),
          const SizedBox(height: 26),
          TextField(controller: username, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'اسم المستخدم', prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: obscure, textInputAction: setup ? TextInputAction.next : TextInputAction.done, onSubmitted: (_) { if (!setup) _submit(); }, decoration: InputDecoration(labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
          if (setup) ...[
            const SizedBox(height: 14),
            TextField(controller: confirm, obscureText: obscure, textInputAction: TextInputAction.done, onSubmitted: (_) => _submit(), decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور', prefixIcon: Icon(Icons.verified_user_outlined))),
          ],
          if (error != null) ...[
            const SizedBox(height: 14),
            Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(12)), child: Text(error!, style: const TextStyle(color: Colors.red))),
          ],
          const SizedBox(height: 22),
          SizedBox(width: double.infinity, height: 54, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _brandGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: _submit,
            child: Text(setup ? 'حفظ الحساب والدخول' : 'دخول آمن', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          )),
          if (setup) const Padding(padding: EdgeInsets.only(top: 14), child: Text('احتفظ بكلمة المرور؛ الحساب المحلي الحالي خاص بهذا الجهاز.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Color(0xFF718078)))),
        ])),
      )),
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  final pages = const [DashboardPage(), ProductsPage(), SalesPage(), AttendancePage(), ShiftPage(), TasksPage()];
  final titles = const ['الرئيسية', 'المخزون', 'المبيعات', 'الفريق', 'الشيفتات والحسابات', 'المهام'];
  void _logout() => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const WelcomePage()), (_) => false);
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: ui.TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: Text('صيدليتي • ${titles[tab]}'), actions: [
        IconButton(tooltip: 'تحديث', onPressed: () => setState(() {}), icon: const Icon(Icons.refresh)),
        IconButton(tooltip: 'تسجيل الخروج', onPressed: _logout, icon: const Icon(Icons.lock_outline)),
      ]),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'المخزون'),
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'المبيعات'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'الفريق'),
          NavigationDestination(icon: Icon(Icons.swap_horiz_rounded), label: 'الشيفتات'),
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
    final discount = TextEditingController(text: '0');
    final largeQty = TextEditingController(text: '0');
    final smallQty = TextEditingController(text: '0');
    final conversion = TextEditingController(text: '1');
    String largeUnit = 'علبة'; String smallUnit = 'قرص';
    const units = ['علبة','شريط','أمبول','فيال','نقط','قرص','زجاجة'];
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder:(ctx,refresh) => Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(title: const Text('إضافة صنف'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الصنف *')),
        const SizedBox(height: 8), TextField(controller: code, decoration: const InputDecoration(labelText: 'الباركود')),
        const SizedBox(height: 8), DropdownButtonFormField<String>(value:largeUnit,decoration:const InputDecoration(labelText:'الوحدة الكبرى'),items:units.map((u)=>DropdownMenuItem(value:u,child:Text(u))).toList(),onChanged:(v)=>refresh(()=>largeUnit=v??'علبة')),
        const SizedBox(height: 8), DropdownButtonFormField<String>(value:smallUnit,decoration:const InputDecoration(labelText:'الوحدة الصغرى'),items:units.map((u)=>DropdownMenuItem(value:u,child:Text(u))).toList(),onChanged:(v)=>refresh(()=>smallUnit=v??'قرص')),
        const SizedBox(height: 8), TextField(controller: conversion, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'عدد الوحدات الصغرى داخل $largeUnit')),
        const SizedBox(height: 8), TextField(controller: largeQty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'عدد $largeUnit')),
        const SizedBox(height: 8), TextField(controller: smallQty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'عدد $smallUnit الإضافية')),
        const SizedBox(height: 8), TextField(controller: cost, keyboardType: const TextInputType.numberWithOptions(decimal:true), decoration: InputDecoration(labelText: 'سعر شراء $largeUnit قبل الخصم')),
        const SizedBox(height: 8), TextField(controller: discount, keyboardType: const TextInputType.numberWithOptions(decimal:true), decoration: const InputDecoration(labelText: 'خصم الشراء %')),
        const SizedBox(height: 8), TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal:true), decoration: InputDecoration(labelText: 'سعر بيع $smallUnit')),
        const SizedBox(height: 8), TextField(controller: min, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'حد التنبيه بـ $smallUnit')),
      ])), actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
      ]),
    )));
    if (ok == true && name.text.trim().isNotEmpty) {
      final factor = (int.tryParse(conversion.text) ?? 1).clamp(1, 1000000).toInt();
      final totalSmallUnits = (int.tryParse(largeQty.text) ?? 0) * factor + (int.tryParse(smallQty.text) ?? 0);
      await PharmacyDb.instance.addProduct(name: name.text.trim(), barcode: code.text.trim(), qty: totalSmallUnits,
        cost: double.tryParse(cost.text) ?? 0, discountPercent: double.tryParse(discount.text) ?? 0,
        largeUnit: largeUnit, smallUnit: smallUnit, unitsPerLarge: factor,
        price: double.tryParse(price.text) ?? 0, minQty: int.tryParse(min.text) ?? 5);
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
              subtitle: Text('المخزون: ${p['quantity']} ${p['small_unit']} • البيع: ${p['sale_price']} ج.م\nشراء بعد الخصم: ${p['cost_price']} ج.م / ${p['large_unit']} • خصم ${p['purchase_discount_percent']}%\nالباركود: ${p['barcode'] ?? '-'}'),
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
