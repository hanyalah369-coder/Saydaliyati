import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';

class ShiftPage extends StatefulWidget {
  const ShiftPage({super.key});
  @override
  State<ShiftPage> createState()=>_ShiftPageState();
}

class _ShiftPageState extends State<ShiftPage> {
  final morning=TextEditingController();
  final evening=TextEditingController();
  final profitRate=TextEditingController();
  String get today=>DateFormat('yyyy-MM-dd').format(DateTime.now());
  String get monthKey=>DateFormat('yyyy-MM').format(DateTime.now());
  static const categories=[
    'إيجار الصيدلية','كهرباء','مياه','إنترنت وتليفون','مرتبات العاملين','سلف ومكافآت',
    'مواصلات وانتقالات','صيانة وإصلاحات','نظافة ومستلزمات تنظيف','أكياس وتغليف','توصيل وطلبات',
    'تسويق وإعلانات','رسوم بنكية وماكينات دفع','ضرائب ورسوم وتراخيص','ضيافة ومشروبات',
    'مستلزمات مكتبية وطباعة','مصروفات تشغيل أخرى'
  ];
  Future<void> _saveShift(bool isMorning) async {
    final value=double.tryParse((isMorning?morning:evening).text.replaceAll(',','.'));
    if(value==null||value<0){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('أدخل مبلغًا صحيحًا أكبر من أو يساوي صفرًا.')));
      return;
    }
    await PharmacyDb.instance.saveShift(date:today,morning:isMorning,amount:value);
    if(mounted){setState((){});ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم حفظ الشيفت.')));}
  }
  Future<void> _saveRate() async {
    final value=double.tryParse(profitRate.text.replaceAll(',','.'));
    if(value==null||value<0||value>100){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('أدخل نسبة من 0 إلى 100.')));
      return;
    }
    await PharmacyDb.instance.saveProfitRate(monthKey,value);
    if(mounted)setState((){});
  }
  Future<void> _addExpense() async {
    final amount=TextEditingController(); final note=TextEditingController();
    String category=categories.first;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>Directionality(
      textDirection:ui.TextDirection.rtl,
      child:AlertDialog(title:const Text('إضافة مصروف للصيدلية'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:category,isExpanded:true,decoration:const InputDecoration(labelText:'بند المصروف'),items:categories.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(),onChanged:(v)=>refresh(()=>category=v??categories.first)),
        const SizedBox(height:10),
        TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'المبلغ بالجنيه')),
        const SizedBox(height:10),
        TextField(controller:note,decoration:const InputDecoration(labelText:'ملاحظات (اختياري)')),
      ])),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ')),
      ]),
    )));
    final value=double.tryParse(amount.text.replaceAll(',','.'));
    if(ok==true&&value!=null&&value>0){
      await PharmacyDb.instance.addExpense(date:today,category:category,amount:value,note:note.text.trim());
      if(mounted)setState((){});
    }
    amount.dispose();note.dispose();
  }
  @override
  void dispose(){morning.dispose();evening.dispose();profitRate.dispose();super.dispose();}

  @override
  Widget build(BuildContext context)=>FutureBuilder<List<dynamic>>(
    future:Future.wait([
      PharmacyDb.instance.shiftsForDay(today),
      PharmacyDb.instance.monthlyShiftReport(DateTime.now().year,DateTime.now().month),
      PharmacyDb.instance.expensesForMonth(DateTime.now().year,DateTime.now().month),
      PharmacyDb.instance.monthlySettings(monthKey),
    ]),
    builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
      if(snapshot.hasError)return Center(child:Text('تعذر تحميل الحسابات: ${snapshot.error}'));
      final day=snapshot.data![0] as Map<String,Object?>?;
      final report=snapshot.data![1] as Map<String,Object?>;
      final expenses=snapshot.data![2] as List<Map<String,Object?>>;
      final settings=snapshot.data![3] as Map<String,Object?>?;
      final m=(day?['morning_sales'] as num?)?.toDouble()??0;
      final e=(day?['evening_sales'] as num?)?.toDouble()??0;
      if(morning.text.isEmpty)morning.text=m==0?'':m.toString();
      if(evening.text.isEmpty)evening.text=e==0?'':e.toString();
      if(profitRate.text.isEmpty)profitRate.text=((settings?['profit_rate'] as num?)?.toString()??'0');
      final money=NumberFormat.currency(locale:'ar',symbol:'ج.م',decimalDigits:2);
      return ListView(padding:const EdgeInsets.all(14),children:[
        const Text('تسجيل الشيفتات اليومية',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        Text(DateFormat('EEEE d MMMM yyyy','ar').format(DateTime.now())),
        Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
          TextField(controller:morning,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'مبيعات شيفت الصباح بالجنيه')),
          const SizedBox(height:8),
          SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>_saveShift(true),icon:const Icon(Icons.save),label:const Text('حفظ شيفت الصباح'))),
          const Divider(height:24),
          TextField(controller:evening,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'مبيعات شيفت المساء بالجنيه')),
          const SizedBox(height:8),
          SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>_saveShift(false),icon:const Icon(Icons.save),label:const Text('حفظ شيفت المساء'))),
          const Divider(height:24),
          _valueRow('إجمالي شيفت اليوم',money.format(m+e),bold:true),
        ]))),
        const SizedBox(height:10),
        const Text('ملخص الشهر',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
        Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
          _valueRow('إجمالي المبيعات الشهرية',money.format((report['sales'] as num).toDouble()),bold:true),
          const SizedBox(height:10),
          TextField(controller:profitRate,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'نسبة الربح التقديرية من المبيعات %')),
          const SizedBox(height:8),
          SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:_saveRate,icon:const Icon(Icons.calculate),label:const Text('حفظ النسبة وحساب الربح'))),
          _valueRow('إجمالي الربح التقديري',money.format((report['gross_profit'] as num).toDouble()),bold:true),
          const Divider(),
          Row(children:[const Expanded(child:Text('المصروفات الشهرية',style:TextStyle(fontWeight:FontWeight.bold))),IconButton(onPressed:_addExpense,icon:const Icon(Icons.add_circle,color:Color(0xFF17483D))),TextButton(onPressed:_addExpense,child:const Text('إضافة مصروف'))]),
          ...expenses.map((x)=>ListTile(contentPadding:EdgeInsets.zero,dense:true,title:Text('${x['category']}'),subtitle:Text('${x['expense_date']}${(x['note'] as String?)?.isNotEmpty==true?' • ${x['note']}':''}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[
            Text(money.format((x['amount'] as num).toDouble()),style:const TextStyle(fontWeight:FontWeight.bold)),
            IconButton(icon:const Icon(Icons.delete_outline,size:20),onPressed:()async{await PharmacyDb.instance.deleteExpense(x['id'] as int);if(mounted)setState((){});}),
          ]))),
          if(expenses.isEmpty)const Padding(padding:EdgeInsets.all(8),child:Text('لم تُسجل مصروفات لهذا الشهر بعد.')),
          _valueRow('إجمالي المصروفات',money.format((report['expenses'] as num).toDouble())),
          const Divider(),
          _valueRow('صافي الربح بعد المصروفات',money.format((report['net_profit'] as num).toDouble()),bold:true),
        ]))),
        const Text('ملاحظة: الربح هنا تقديري = إجمالي المبيعات × نسبة الربح التي تدخلها يدويًا، ثم يُخصم إجمالي المصروفات.'),
      ]);
    },
  );
  Widget _valueRow(String label,String value,{bool bold=false})=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
    Expanded(child:Text(label,style:TextStyle(fontWeight:bold?FontWeight.bold:FontWeight.normal))),
    Text(value,style:TextStyle(fontWeight:bold?FontWeight.bold:FontWeight.normal)),
  ]));
}
