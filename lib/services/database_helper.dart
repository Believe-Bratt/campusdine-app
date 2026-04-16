import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'campusdine.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Orders table
    await db.execute('''
      CREATE TABLE orders(
        id TEXT PRIMARY KEY,
        customer_name TEXT,
        vendor_name TEXT,
        phone_number TEXT,
        address TEXT,
        total_amount REAL,
        order_time TEXT,
        vendor_id TEXT,
        payment_method TEXT,
        delivery_method TEXT,
        status TEXT
      )
    ''');

    // Order Items table
    await db.execute('''
      CREATE TABLE order_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id TEXT,
        meal_id TEXT,
        meal_name TEXT,
        meal_price REAL,
        quantity INTEGER,
        FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE
      )
    ''');

    // Vendors table (for caching)
    await db.execute('''
      CREATE TABLE vendors(
        id TEXT PRIMARY KEY,
        name TEXT,
        description TEXT,
        image TEXT,
        rating REAL,
        is_open INTEGER,
        address TEXT,
        category TEXT
      )
    ''');

    // Meals table (for caching per vendor)
    await db.execute('''
      CREATE TABLE meals(
        id TEXT PRIMARY KEY,
        vendor_id TEXT,
        name TEXT,
        description TEXT,
        price REAL,
        image TEXT,
        category TEXT,
        is_available INTEGER
      )
    ''');

    // Newsletters table
    await db.execute('''
      CREATE TABLE newsletters(
        id TEXT PRIMARY KEY,
        title TEXT,
        content TEXT,
        image_url TEXT,
        date TEXT,
        author TEXT
      )
    ''');

    // Categories table
    await db.execute('''
      CREATE TABLE categories(
        id TEXT PRIMARY KEY,
        name TEXT,
        emoji TEXT,
        color TEXT
      )
    ''');
  }

  // --- Orders ---
  Future<void> saveOrders(List<Map<String, dynamic>> ordersJson) async {
    final db = await database;
    await db.transaction((txn) async {
      for (var order in ordersJson) {
        // Parse basic order info
        await txn.insert(
          'orders',
          {
            'id': order['id']?.toString() ?? '',
            'customer_name': order['customer_name'] ?? '',
            'vendor_name': order['vendor_name'] ?? '',
            'phone_number': order['phone_number'] ?? '',
            'address': order['delivery_location'] ?? '',
            'total_amount': order['total_amount'] ?? 0.0,
            'order_time': order['order_time'] ?? '',
            'vendor_id': order['vendor_id']?.toString() ?? '',
            'payment_method': order['payment_method'] ?? '',
            'delivery_method': order['delivery_method'] ?? '',
            'status': order['status'] ?? 'pending',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        // Save items
        if (order['items'] != null) {
          final orderId = order['id']?.toString() ?? '';
          await txn.delete('order_items', where: 'order_id = ?', whereArgs: [orderId]);
          for (var item in order['items']) {
            await txn.insert('order_items', {
              'order_id': orderId,
              'meal_id': item['product_id']?.toString() ?? item['meal_id']?.toString() ?? '',
              'meal_name': item['meal']?['name'] ?? '',
              'meal_price': item['meal']?['price'] ?? 0.0,
              'quantity': item['quantity'] ?? 1,
            });
          }
        }
      }
    });
  }

  Future<List<Map<String, dynamic>>> getOrders({String? vendorId}) async {
    final db = await database;
    final List<Map<String, dynamic>> orders;
    if (vendorId != null) {
      orders = await db.query('orders', where: 'vendor_id = ?', whereArgs: [vendorId], orderBy: 'order_time DESC');
    } else {
      orders = await db.query('orders', orderBy: 'order_time DESC');
    }

    List<Map<String, dynamic>> result = [];
    for (var order in orders) {
      var fullOrder = Map<String, dynamic>.from(order);
      final items = await db.query('order_items', where: 'order_id = ?', whereArgs: [order['id']]);
      fullOrder['items'] = items.map((i) => {
        'product_id': i['meal_id'],
        'quantity': i['quantity'],
        'meal': {
          'id': i['meal_id'],
          'name': i['meal_name'],
          'price': i['meal_price'],
        }
      }).toList();
      result.add(fullOrder);
    }
    return result;
  }

  // --- Vendors ---
  Future<void> saveVendors(List<Map<String, dynamic>> vendorsJson) async {
    final db = await database;
    await db.transaction((txn) async {
      for (var vendor in vendorsJson) {
        await txn.insert(
          'vendors',
          {
            'id': vendor['id']?.toString() ?? '',
            'name': vendor['store_name'] ?? vendor['name'] ?? '',
            'description': vendor['description'] ?? '',
            'image': vendor['logo'] ?? vendor['image'] ?? '',
            'rating': vendor['rating'] ?? 4.5,
            'is_open': (vendor['is_open'] == true || vendor['is_open'] == 1) ? 1 : 0,
            'address': vendor['address'] ?? '',
            'category': vendor['category'] ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> getVendors() async {
    final db = await database;
    return await db.query('vendors');
  }

  // --- Meals ---
  Future<void> saveMeals(String vendorId, List<Map<String, dynamic>> mealsJson) async {
    final db = await database;
    await db.transaction((txn) async {
      // Clear existing meals for this vendor to ensure sync
      await txn.delete('meals', where: 'vendor_id = ?', whereArgs: [vendorId]);
      for (var meal in mealsJson) {
        await txn.insert(
          'meals',
          {
            'id': meal['id']?.toString() ?? '',
            'vendor_id': vendorId,
            'name': meal['name'] ?? '',
            'description': meal['description'] ?? '',
            'price': meal['price'] ?? 0.0,
            'image': meal['image'] ?? '',
            'category': meal['category'] ?? '',
            'is_available': (meal['is_available'] == true || meal['is_available'] == 1) ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> getMealsByVendor(String vendorId) async {
    final db = await database;
    return await db.query('meals', where: 'vendor_id = ?', whereArgs: [vendorId]);
  }

  // --- Newsletters ---
  Future<void> saveNewsletters(List<Map<String, dynamic>> newslettersJson) async {
    final db = await database;
    await db.transaction((txn) async {
      for (var newsletter in newslettersJson) {
        await txn.insert(
          'newsletters',
          {
            'id': newsletter['id']?.toString() ?? '',
            'title': newsletter['title'] ?? '',
            'content': newsletter['content'] ?? '',
            'image_url': newsletter['image_url'] ?? '',
            'date': newsletter['date'] ?? '',
            'author': newsletter['author'] ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> getNewsletters() async {
    final db = await database;
    return await db.query('newsletters');
  }

  // --- Categories ---
  Future<void> saveCategories(List<Map<String, dynamic>> categoriesJson) async {
    final db = await database;
    await db.transaction((txn) async {
      for (var category in categoriesJson) {
        await txn.insert(
          'categories',
          {
            'id': category['id']?.toString() ?? '',
            'name': category['name'] ?? '',
            'emoji': category['emoji'] ?? '',
            'color': category['color'] ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await database;
    return await db.query('categories');
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete('orders');
    await db.delete('order_items');
    await db.delete('vendors');
    await db.delete('meals');
    await db.delete('newsletters');
    await db.delete('categories');
  }
}
