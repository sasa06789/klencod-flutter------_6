import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool dark = false;

  @override
  void initState() {
    super.initState();
    loadTheme();
  }

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => dark = prefs.getBool('dark') ?? false);
  }

  Future<void> toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => dark = !dark);
    await prefs.setBool('dark', dark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'قطع الغيار',
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorSchemeSeed: Colors.orange,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.orange,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: HomePage(dark: dark, onToggleTheme: toggleTheme),
    );
  }
}

class Item {
  String name;
  double wholesale;
  double price;
  int qty;

  Item({
    required this.name,
    required this.wholesale,
    required this.price,
    required this.qty,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'wholesale': wholesale,
        'price': price,
        'qty': qty,
      };

  factory Item.fromJson(Map<String, dynamic> json) => Item(
        name: json['name'],
        wholesale: (json['wholesale'] as num?)?.toDouble() ?? 0,
        price: (json['price'] as num).toDouble(),
        qty: json['qty'],
      );
}

class HomePage extends StatefulWidget {
  final bool dark;
  final VoidCallback onToggleTheme;

  const HomePage({
    super.key,
    required this.dark,
    required this.onToggleTheme,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Item> items = [];
  String search = '';

  @override
  void initState() {
    super.initState();
    loadItems();
  }

  Future<void> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('items');
    if (data != null) {
      final List decoded = jsonDecode(data);
      setState(() {
        items = decoded.map((e) => Item.fromJson(e)).toList();
      });
    }
  }

  Future<void> saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'items',
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  void showForm({Item? item}) {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final wholesaleCtrl =
        TextEditingController(text: item?.wholesale.toString() ?? '');
    final priceCtrl =
        TextEditingController(text: item?.price.toString() ?? '');
    final qtyCtrl =
        TextEditingController(text: item?.qty.toString() ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(item == null ? 'إضافة قطعة' : 'تعديل قطعة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم القطعة',
                  hintText: 'مثال: تيل فرامل',
                ),
              ),
              TextField(
                controller: wholesaleCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'سعر الجملة بالجنيه',
                ),
              ),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'سعر البيع بالجنيه',
                ),
              ),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'الكمية',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty ||
                  wholesaleCtrl.text.isEmpty ||
                  priceCtrl.text.isEmpty ||
                  qtyCtrl.text.isEmpty) {
                return;
              }

              setState(() {
                if (item == null) {
                  items.add(Item(
                    name: nameCtrl.text.trim(),
                    wholesale: double.parse(wholesaleCtrl.text),
                    price: double.parse(priceCtrl.text),
                    qty: int.parse(qtyCtrl.text),
                  ));
                } else {
                  item.name = nameCtrl.text.trim();
                  item.wholesale = double.parse(wholesaleCtrl.text);
                  item.price = double.parse(priceCtrl.text);
                  item.qty = int.parse(qtyCtrl.text);
                }
              });

              saveItems();
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void sell(Item item) {
    if (item.qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('القطعة دي خلصت من المخزن')),
      );
      return;
    }

    setState(() => item.qty--);
    saveItems();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'اتباعت قطعة من ${item.name}، مكسبك ${item.price - item.wholesale} جنيه',
        ),
      ),
    );
  }

  void deleteItem(Item item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف القطعة؟'),
        content: Text('هتحذف ${item.name} خالص من البضاعة'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('لأ'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => items.remove(item));
              saveItems();
              Navigator.pop(context);
            },
            child: const Text('احذف'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = items
        .where((e) => e.name.toLowerCase().contains(search.toLowerCase()))
        .toList();

    final totalSell =
        items.fold<double>(0, (sum, e) => sum + e.price * e.qty);
    final totalWholesale =
        items.fold<double>(0, (sum, e) => sum + e.wholesale * e.qty);
    final totalQty = items.fold<int>(0, (sum, e) => sum + e.qty);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('🏍️ قطع غيار الموتوسيكلات'),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: widget.dark ? 'الوضع العادي' : 'الوضع الليلي',
              icon: Icon(widget.dark ? Icons.light_mode : Icons.dark_mode),
              onPressed: widget.onToggleTheme,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showForm(),
          icon: const Icon(Icons.add),
          label: const Text('إضافة بضاعة'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('أنواع البضاعة'),
                              Text(
                                '${items.length}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              const Text('كل القطع'),
                              Text(
                                '$totalQty',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('قيمة البضاعة جملة: $totalWholesale جنيه'),
                      Text('قيمة البضاعة بيع: $totalSell جنيه'),
                      Text(
                        'المكسب المتوقع: ${totalSell - totalWholesale} جنيه',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => search = v),
                decoration: const InputDecoration(
                  labelText: 'دور على قطعة',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: shown.isEmpty
                    ? const Center(
                        child: Text(
                          'مفيش بضاعة لسه\nدوس إضافة بضاعة تحت',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18),
                        ),
                      )
                    : ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final item = shown[i];
                          final low = item.qty <= 2;

                          return Card(
                            child: ListTile(
                              leading: Icon(
                                Icons.build,
                                color: low ? Colors.red : Colors.orange,
                              ),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              subtitle: Text(
                                'سعر الجملة: ${item.wholesale} جنيه\n'
                                'سعر البيع: ${item.price} جنيه\n'
                                'مكسب القطعة: ${item.price - item.wholesale} جنيه\n'
                                'الكمية: ${item.qty}'
                                '${low ? '  ⚠️ قربت تخلص' : ''}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.shopping_cart,
                                      color: Colors.green,
                                    ),
                                    onPressed: () => sell(item),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    onPressed: () => showForm(item: item),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => deleteItem(item),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 70),
            ],
          ),
        ),
      ),
    );
  }
}