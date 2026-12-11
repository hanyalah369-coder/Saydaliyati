import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class PharmacyDb {
  PharmacyDb._();
  static final instance = PharmacyDb._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'saydaliyati.db');
    _db = await openDatabase(path, version: 3,
      onCreate: (db, version) async { await _createBase(db); await _createStaffTables(db); await _createShiftTables(db); },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute("ALTER TABLE products ADD COLUMN purchase_discount_percent REAL NOT NULL DEFAULT 0");
          await db.execute("ALTER TABLE products ADD COLUMN cost_price_before_discount REAL NOT NULL DEFAULT 0");
          await db.execute("ALTER TABLE products ADD COLUMN large_unit TEXT NOT NULL DEFAULT 'علبة'");
          await db.execute("ALTER TABLE products ADD COLUMN small_unit TEXT NOT NULL DEFAULT 'قرص'");
          await db.execute("ALTER TABLE products ADD COLUMN units_per_large INTEGER NOT NULL DEFAULT 1");
          await db.execute("UPDATE products SET cost_price_before_discount=cost_price");
          await _createStaffTables(db);
        }
        if (oldVersion < 3) { await _createStaffTables(db); await _createShiftTables(db); }
      });
    return _db!;
  }

  Future<void> _createBase(Database db) async {
    await db.execute('''CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,barcode TEXT UNIQUE,quantity INTEGER NOT NULL DEFAULT 0,cost_price REAL NOT NULL DEFAULT 0,sale_price REAL NOT NULL DEFAULT 0,min_quantity INTEGER NOT NULL DEFAULT 5,purchase_discount_percent REAL NOT NULL DEFAULT 0,cost_price_before_discount REAL NOT NULL DEFAULT 0,large_unit TEXT NOT NULL DEFAULT 'علبة',small_unit TEXT NOT NULL DEFAULT 'قرص',units_per_large INTEGER NOT NULL DEFAULT 1,created_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,local_uuid TEXT NOT NULL UNIQUE,total REAL NOT NULL,created_at TEXT NOT NULL,sync_status TEXT NOT NULL DEFAULT 'pending')''');
    await db.execute('''CREATE TABLE sale_items(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER NOT NULL,product_id INTEGER NOT NULL,quantity INTEGER NOT NULL,unit_price REAL NOT NULL)''');
    await db.execute('''CREATE TABLE tasks(id INTEGER PRIMARY KEY AUTOINCREMENT,title TEXT NOT NULL,done INTEGER NOT NULL DEFAULT 0,created_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE sync_queue(id INTEGER PRIMARY KEY AUTOINCREMENT,entity TEXT NOT NULL,entity_id TEXT NOT NULL,operation TEXT NOT NULL,payload TEXT NOT NULL,created_at TEXT NOT NULL,attempts INTEGER NOT NULL DEFAULT 0)''');
    for (final title in ['مراجعة النواقص','مراجعة الخزينة','متابعة طلبات العملاء']) {
      await db.insert('tasks', {'title':title,'created_at':DateTime.now().toIso8601String()});
    }
  }

  Future<void> _createStaffTables(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS staff(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,hourly_rate REAL NOT NULL DEFAULT 0,active INTEGER NOT NULL DEFAULT 1,created_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS attendance(id INTEGER PRIMARY KEY AUTOINCREMENT,staff_id INTEGER NOT NULL,work_date TEXT NOT NULL,status TEXT NOT NULL DEFAULT 'present',check_in TEXT,check_out TEXT,worked_minutes INTEGER NOT NULL DEFAULT 0,UNIQUE(staff_id,work_date),FOREIGN KEY(staff_id) REFERENCES staff(id) ON DELETE CASCADE)''');
  }

  Future<void> _createShiftTables(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS daily_shifts(work_date TEXT PRIMARY KEY,morning_sales REAL NOT NULL DEFAULT 0,evening_sales REAL NOT NULL DEFAULT 0,updated_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS pharmacy_expenses(id INTEGER PRIMARY KEY AUTOINCREMENT,expense_date TEXT NOT NULL,category TEXT NOT NULL,amount REAL NOT NULL,note TEXT,created_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS monthly_settings(month_key TEXT PRIMARY KEY,profit_rate REAL NOT NULL DEFAULT 0)''');
  }

  Future<void> addProduct({required String name,required String barcode,required int qty,required double cost,required double price,required int minQty,double discountPercent=0,String largeUnit='علبة',String smallUnit='قرص',int unitsPerLarge=1}) async {
    final discount=discountPercent.clamp(0,100).toDouble();
    await (await database).insert('products',{
      'name':name,'barcode':barcode.isEmpty?null:barcode,'quantity':qty,
      'cost_price':cost*(1-discount/100),'cost_price_before_discount':cost,
      'purchase_discount_percent':discount,'large_unit':largeUnit,'small_unit':smallUnit,
      'units_per_large':unitsPerLarge<1?1:unitsPerLarge,'sale_price':price,'min_quantity':minQty,
      'created_at':DateTime.now().toIso8601String()
    },conflictAlgorithm:ConflictAlgorithm.abort);
  }
  Future<List<Map<String,Object?>>> products() async => (await database).query('products',orderBy:'name COLLATE NOCASE');

  Future<void> createSale(int productId,int quantity) async {
    if(quantity<=0) throw Exception('الكمية غير صحيحة');
    final db=await database;
    await db.transaction((txn) async {
      final rows=await txn.query('products',where:'id=?',whereArgs:[productId],limit:1);
      if(rows.isEmpty) throw Exception('الصنف غير موجود');
      final product=rows.first; final available=product['quantity'] as int;
      if(available<quantity) throw Exception('الكمية المتاحة غير كافية');
      final price=(product['sale_price'] as num).toDouble();
      final saleId=await txn.insert('sales',{'local_uuid':const Uuid().v4(),'total':price*quantity,'created_at':DateTime.now().toIso8601String(),'sync_status':'pending'});
      await txn.insert('sale_items',{'sale_id':saleId,'product_id':productId,'quantity':quantity,'unit_price':price});
      await txn.update('products',{'quantity':available-quantity},where:'id=?',whereArgs:[productId]);
      await txn.insert('sync_queue',{'entity':'sale','entity_id':'$saleId','operation':'insert','payload':'{"sale_id":$saleId,"total":${price*quantity}}','created_at':DateTime.now().toIso8601String()});
    });
  }

  Future<Map<String,Object?>> dashboard() async {
    final db=await database; final today=DateTime.now().toIso8601String().substring(0,10);
    final sales=await db.rawQuery("SELECT COALESCE(SUM(total),0) AS v,COUNT(*) AS c FROM sales WHERE substr(created_at,1,10)=?",[today]);
    final products=await db.rawQuery('SELECT COUNT(*) AS c FROM products');
    final low=await db.rawQuery('SELECT COUNT(*) AS c FROM products WHERE quantity<=min_quantity');
    return {'sales':sales.first['v'],'invoices':sales.first['c'],'products':products.first['c'],'low':low.first['c']};
  }

  Future<List<Map<String,Object?>>> tasks() async => (await database).query('tasks',orderBy:'id DESC');
  Future<void> addTask(String title) async => (await database).insert('tasks',{'title':title,'created_at':DateTime.now().toIso8601String()});
  Future<void> setTaskDone(int id,bool done) async => (await database).update('tasks',{'done':done?1:0},where:'id=?',whereArgs:[id]);
  Future<List<Map<String,Object?>>> staff() async => (await database).query('staff',where:'active=1',orderBy:'name COLLATE NOCASE');
  Future<void> addStaff({required String name,required double hourlyRate}) async => (await database).insert('staff',{'name':name,'hourly_rate':hourlyRate,'created_at':DateTime.now().toIso8601String()});

  Future<Map<String,Object?>?> attendanceForDay(int staffId,String date) async {
    final rows=await (await database).query('attendance',where:'staff_id=? AND work_date=?',whereArgs:[staffId,date],limit:1);
    return rows.isEmpty?null:rows.first;
  }
  Future<void> saveCheckIn({required int staffId,required String date,required String time}) async {
    final db=await database;
    await db.insert('attendance',{'staff_id':staffId,'work_date':date,'status':'present','check_in':time,'check_out':null,'worked_minutes':0},
      conflictAlgorithm:ConflictAlgorithm.ignore);
    await db.update('attendance',{'status':'present','check_in':time},where:'staff_id=? AND work_date=?',whereArgs:[staffId,date]);
  }
  Future<void> saveCheckOut({required int staffId,required String date,required String time}) async {
    final db=await database;
    final record=await attendanceForDay(staffId,date);
    if(record==null || record['check_in']==null) throw Exception('سجّل الحضور أولاً');
    final startParts=(record['check_in'] as String).split(':').map(int.parse).toList();
    final endParts=time.split(':').map(int.parse).toList();
    final from=startParts[0]*60+startParts[1];
    var to=endParts[0]*60+endParts[1]; if(to<from) to+=1440;
    await db.update('attendance',{'check_out':time,'worked_minutes':to-from},
      where:'staff_id=? AND work_date=?',whereArgs:[staffId,date]);
  }
  Future<void> markAttendanceStatus({required int staffId,required String date,required String status}) async {
    await (await database).insert('attendance',{'staff_id':staffId,'work_date':date,'status':status,'worked_minutes':0},
      conflictAlgorithm:ConflictAlgorithm.ignore);
    await (await database).update('attendance',{'status':status,'check_in':null,'check_out':null,'worked_minutes':0},
      where:'staff_id=? AND work_date=?',whereArgs:[staffId,date]);
  }
  Future<List<Map<String,Object?>>> attendanceForMonth(int year,int month) async {
    final prefix='$year-${month.toString().padLeft(2,'0')}';
    return (await database).query('attendance',where:'work_date LIKE ?',whereArgs:['$prefix%']);
  }

  Future<Map<String,Object?>?> shiftsForDay(String date) async {
    final rows=await (await database).query('daily_shifts',where:'work_date=?',whereArgs:[date],limit:1);
    return rows.isEmpty?null:rows.first;
  }
  Future<void> saveShift({required String date,required bool morning,required double amount}) async {
    final db=await database;
    final old=await shiftsForDay(date);
    final morningValue=morning?amount:((old?['morning_sales'] as num?)?.toDouble()??0);
    final eveningValue=morning?((old?['evening_sales'] as num?)?.toDouble()??0):amount;
    await db.insert('daily_shifts',{'work_date':date,'morning_sales':morningValue,'evening_sales':eveningValue,'updated_at':DateTime.now().toIso8601String()},
      conflictAlgorithm:ConflictAlgorithm.replace);
  }
  Future<Map<String,Object?>?> monthlySettings(String monthKey) async {
    final rows=await (await database).query('monthly_settings',where:'month_key=?',whereArgs:[monthKey],limit:1);
    return rows.isEmpty?null:rows.first;
  }
  Future<void> saveProfitRate(String monthKey,double rate) async =>
    (await database).insert('monthly_settings',{'month_key':monthKey,'profit_rate':rate.clamp(0,100).toDouble()},conflictAlgorithm:ConflictAlgorithm.replace);
  Future<void> addExpense({required String date,required String category,required double amount,String? note}) async =>
    (await database).insert('pharmacy_expenses',{'expense_date':date,'category':category,'amount':amount,'note':note,'created_at':DateTime.now().toIso8601String()});
  Future<void> deleteExpense(int id) async => (await database).delete('pharmacy_expenses',where:'id=?',whereArgs:[id]);
  Future<Map<String,Object?>> monthlyShiftReport(int year,int month) async {
    final key='$year-${month.toString().padLeft(2,'0')}';
    final db=await database;
    final shifts=await db.rawQuery("SELECT COALESCE(SUM(morning_sales+evening_sales),0) AS total FROM daily_shifts WHERE substr(work_date,1,7)=?",[key]);
    final expenses=await db.rawQuery("SELECT COALESCE(SUM(amount),0) AS total FROM pharmacy_expenses WHERE substr(expense_date,1,7)=?",[key]);
    final settings=await monthlySettings(key);
    final sales=(shifts.first['total'] as num).toDouble();
    final expenseTotal=(expenses.first['total'] as num).toDouble();
    final rate=((settings?['profit_rate'] as num?)?.toDouble()??0);
    final gross=sales*rate/100;
    return {'month_key':key,'sales':sales,'expenses':expenseTotal,'profit_rate':rate,'gross_profit':gross,'net_profit':gross-expenseTotal};
  }
  Future<List<Map<String,Object?>>> expensesForMonth(int year,int month) async {
    final key='$year-${month.toString().padLeft(2,'0')}';
    return (await database).query('pharmacy_expenses',where:'expense_date LIKE ?',whereArgs:['$key%'],orderBy:'expense_date DESC,id DESC');
  }
}
