import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';
class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});
  @override State<AttendancePage> createState()=>_AttendancePageState();
}
class _AttendancePageState extends State<AttendancePage>{
  Future<void> _addStaff() async {
    final name=TextEditingController();final rate=TextEditingController(text:'0');
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(
      title:const Text('إضافة موظف'),content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:name,decoration:const InputDecoration(labelText:'اسم الموظف')),
        const SizedBox(height:8),TextField(controller:rate,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'سعر الساعة بالجنيه'))]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ'))])));
    if(ok==true&&name.text.trim().isNotEmpty){await PharmacyDb.instance.addStaff(name:name.text.trim(),hourlyRate:double.tryParse(rate.text)??0);if(mounted)setState((){});}
    name.dispose();rate.dispose();
  }
  Future<void> _record(Map<String,Object?> p) async {
    String status='present';TimeOfDay? start;TimeOfDay? end;
    final today=DateFormat('yyyy-MM-dd').format(DateTime.now());
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(
      title:Text('تسجيل دوام ${p['name']}'),content:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:status,decoration:const InputDecoration(labelText:'الحالة'),items:const [
          DropdownMenuItem(value:'present',child:Text('حضور')),DropdownMenuItem(value:'absent',child:Text('غياب')),DropdownMenuItem(value:'leave',child:Text('إجازة'))],
          onChanged:(v)=>refresh(()=>status=v??'present')),
        OutlinedButton(onPressed:()async{final t=await showTimePicker(context:ctx,initialTime:TimeOfDay.now());if(t!=null)refresh(()=>start=t);},child:Text(start==null?'تحديد الحضور':'الحضور: ${start!.format(ctx)}')),
        OutlinedButton(onPressed:()async{final t=await showTimePicker(context:ctx,initialTime:TimeOfDay.now());if(t!=null)refresh(()=>end=t);},child:Text(end==null?'تحديد الانصراف':'الانصراف: ${end!.format(ctx)}'))]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ'))])))));
    if(ok==true){
      var mins=0;if(status=='present'&&start!=null&&end!=null){final a=start!.hour*60+start!.minute;var b=end!.hour*60+end!.minute;if(b<a)b+=1440;mins=b-a;}
      await PharmacyDb.instance.saveAttendance(staffId:p['id'] as int,date:today,status:status,
        checkIn:start==null?null:'${start!.hour.toString().padLeft(2,'0')}:${start!.minute.toString().padLeft(2,'0')}',
        checkOut:end==null?null:'${end!.hour.toString().padLeft(2,'0')}:${end!.minute.toString().padLeft(2,'0')}',workedMinutes:mins);
      if(mounted)setState((){});
    }
  }
  @override Widget build(BuildContext context)=>FutureBuilder(
    future:Future.wait([PharmacyDb.instance.staff(),PharmacyDb.instance.attendanceForMonth(DateTime.now().year,DateTime.now().month)]),
    builder:(context,snap){
      if(!snap.hasData)return const Center(child:CircularProgressIndicator());
      final people=snap.data![0] as List<Map<String,Object?>>;final rows=snap.data![1] as List<Map<String,Object?>>;
      final totals=<int,int>{};for(final r in rows){final id=r['staff_id'] as int;totals[id]=(totals[id]??0)+(r['worked_minutes'] as int);}
      final money=NumberFormat.currency(locale:'ar',symbol:'ج.م',decimalDigits:2);
      return ListView(padding:const EdgeInsets.all(14),children:[
        Row(children:[const Expanded(child:Text('الحضور والانصراف والمرتبات',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),FilledButton.icon(onPressed:_addStaff,icon:const Icon(Icons.person_add),label:const Text('موظف'))]),
        const Card(child:Padding(padding:EdgeInsets.all(12),child:Text('المرتب = (إجمالي ساعات العمل × سعر الساعة) ÷ 26'))),
        if(people.isEmpty)const Text('أضف الموظفين لبدء تسجيل الحضور والغياب.'),
        ...people.map((p){final id=p['id'] as int;final hours=(totals[id]??0)/60;final rate=(p['hourly_rate'] as num).toDouble();final salary=hours*rate/26;
          return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${p['name']}',style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
            Text('سعر الساعة: ${money.format(rate)}'),Text('إجمالي الساعات: ${hours.toStringAsFixed(2)}'),
            Text('المرتب المحسوب: ${money.format(salary)}',style:const TextStyle(fontWeight:FontWeight.bold)),
            Align(alignment:Alignment.centerLeft,child:FilledButton.tonal(onPressed:()=>_record(p),child:const Text('تسجيل حضور / غياب اليوم')))])));
        }),
      ]);
    });
}
