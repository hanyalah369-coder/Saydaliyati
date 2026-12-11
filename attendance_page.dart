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
  String get today => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _addStaff() async {
    final name=TextEditingController(); final rate=TextEditingController(text:'0');
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>Directionality(
      textDirection:ui.TextDirection.rtl,
      child:AlertDialog(title:const Text('إضافة موظف'),content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:name,decoration:const InputDecoration(labelText:'اسم الموظف')),
        const SizedBox(height:8),
        TextField(controller:rate,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'سعر الساعة بالجنيه')),
      ]),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ')),
      ]),
    ));
    if(ok==true && name.text.trim().isNotEmpty){
      await PharmacyDb.instance.addStaff(name:name.text.trim(),hourlyRate:double.tryParse(rate.text)??0);
      if(mounted)setState((){});
    }
    name.dispose(); rate.dispose();
  }

  Future<void> _pickAndSaveTime(Map<String,Object?> person,{required bool checkIn}) async {
    final picked=await showTimePicker(context:context,initialTime:TimeOfDay.now());
    if(picked==null)return;
    final time='${picked.hour.toString().padLeft(2,'0')}:${picked.minute.toString().padLeft(2,'0')}';
    try {
      if(checkIn){
        await PharmacyDb.instance.saveCheckIn(staffId:person['id'] as int,date:today,time:time);
      } else {
        await PharmacyDb.instance.saveCheckOut(staffId:person['id'] as int,date:today,time:time);
      }
      if(mounted)setState((){});
    } catch(e) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().replaceFirst('Exception: ',''))));
    }
  }

  Future<void> _markStatus(Map<String,Object?> person,String status) async {
    await PharmacyDb.instance.markAttendanceStatus(staffId:person['id'] as int,date:today,status:status);
    if(mounted)setState((){});
  }

  @override
  Widget build(BuildContext context) {
    final now=DateTime.now();
    return FutureBuilder<List<List<Map<String,Object?>>>>(
      future:Future.wait([PharmacyDb.instance.staff(),PharmacyDb.instance.attendanceForMonth(now.year,now.month)]),
      builder:(context,snapshot){
        if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
        if(snapshot.hasError)return Center(child:Text('تعذر تحميل بيانات الموظفين: ${snapshot.error}'));
        final people=snapshot.data![0]; final records=snapshot.data![1];
        final todayRecords=<int,Map<String,Object?>>{};
        final totals=<int,int>{};
        for(final r in records){
          final id=r['staff_id'] as int;
          totals[id]=(totals[id]??0)+(r['worked_minutes'] as int);
          if(r['work_date']==today)todayRecords[id]=r;
        }
        final money=NumberFormat.currency(locale:'ar',symbol:'ج.م',decimalDigits:2);
        return ListView(padding:const EdgeInsets.all(14),children:[
          Row(children:[
            const Expanded(child:Text('الحضور والانصراف والمرتبات',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
            FilledButton.icon(onPressed:_addStaff,icon:const Icon(Icons.person_add),label:const Text('موظف')),
          ]),
          const SizedBox(height:8),
          Card(child:Padding(padding:const EdgeInsets.all(12),child:Text('تسجيل اليوم: ${DateFormat('EEEE d MMMM yyyy','ar').format(now)}\nسجّل الحضور واحفظه عند الوصول، ثم سجّل الانصراف واحفظه عند نهاية الشيفت. ساعات كل يوم تُضاف تلقائيًا لإجمالي الشهر.\nالمرتب = (إجمالي ساعات العمل × سعر الساعة) ÷ 26',style:const TextStyle(height:1.6)))),
          if(people.isEmpty)const Text('أضف الموظفين لبدء تسجيل الحضور والانصراف.'),
          ...people.map((person){
            final id=person['id'] as int; final rec=todayRecords[id];
            final minutes=totals[id]??0; final hours=minutes/60;
            final rate=(person['hourly_rate'] as num).toDouble(); final salary=hours*rate/26;
            final inTime=rec?['check_in'] as String?; final outTime=rec?['check_out'] as String?;
            final status=rec?['status'] as String? ?? 'لم يسجل';
            final workedToday=(rec?['worked_minutes'] as int? ?? 0);
            return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('${person['name']}',style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
              Text('حالة اليوم: ${status=='present'?'حضور':status=='absent'?'غياب':status=='leave'?'إجازة':'لم يسجل'}'),
              Text('الحضور: ${inTime??'لم يُسجل'}   •   الانصراف: ${outTime??'لم يُسجل'}'),
              Text('ساعات اليوم: ${(workedToday/60).toStringAsFixed(2)}'),
              Text('إجمالي ساعات الشهر: ${hours.toStringAsFixed(2)}'),
              Text('المرتب المحسوب: ${money.format(salary)}',style:const TextStyle(fontWeight:FontWeight.bold)),
              const SizedBox(height:8),
              Wrap(spacing:8,runSpacing:8,children:[
                FilledButton.icon(onPressed:inTime==null?()=>_pickAndSaveTime(person,checkIn:true):null,icon:const Icon(Icons.login),label:const Text('تسجيل الحضور')),
                FilledButton.tonalIcon(onPressed:inTime!=null&&outTime==null?()=>_pickAndSaveTime(person,checkIn:false):null,icon:const Icon(Icons.logout),label:const Text('تسجيل الانصراف')),
                PopupMenuButton<String>(tooltip:'تسجيل حالة اليوم',onSelected:(v)=>_markStatus(person,v),itemBuilder:(_)=>const[
                  PopupMenuItem(value:'absent',child:Text('تسجيل غياب')),
                  PopupMenuItem(value:'leave',child:Text('تسجيل إجازة')),
                ],child:const Chip(label:Text('غياب / إجازة'))),
              ]),
            ])));
          }),
        ]);
      },
    );
  }
}
