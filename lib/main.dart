import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey =
    String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseKey,
    );
  }

  runApp(const SaffronApp());
}

class SaffronApp extends StatelessWidget {
  const SaffronApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'بازار زعفران',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B52),
        ),
        fontFamily: 'Roboto',
      ),
      home: const MarketHome(),
    );
  }
}

class MarketHome extends StatefulWidget {
  const MarketHome({super.key});

  @override
  State<MarketHome> createState() => _MarketHomeState();
}

class _MarketHomeState extends State<MarketHome> {
  String filter = 'همه';

  bool get connected =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  final List<String> products = const [
    'گل زعفران',
    'زعفران خشک طبیعی',
    'زعفران نگین',
    'زعفران پوشال',
    'زعفران سفید',
    'زعفران نرمه',
    'پیاز زعفران',
  ];

  final List<Map<String, dynamic>> demo = [
    {
      'type': 'buy',
      'product': 'گل زعفران',
      'city': 'قائنات',
      'quantity_kg': 50,
      'price_per_kg': null,
      'contact_phone': '',
      'description': 'خریدار گل زعفران',
    },
    {
      'type': 'sell',
      'product': 'زعفران نگین',
      'city': 'تربت حیدریه',
      'quantity_kg': 2,
      'price_per_kg': null,
      'contact_phone': '',
      'description': 'فروش نگین زعفران',
    },
  ];

  Future<List<Map<String, dynamic>>> loadListings() async {
    if (!connected) {
      return demo;
    }

    final result = await Supabase.instance.client
        .from('listings')
        .select()
        .eq('status', 'active')
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> addListing() async {
    if (!connected) {
      showMessage('اتصال پایگاه داده برقرار نیست.');
      return;
    }

    if (Supabase.instance.client.auth.currentUser == null) {
      showMessage(
        'برای ثبت آگهی ابتدا باید وارد حساب کاربری شوید. بخش ورود هنوز آماده نشده است.',
      );
      return;
    }

    String type = 'فروش';
    String product = products.first;

    final city = TextEditingController();
    final quantity = TextEditingController();
    final price = TextEditingController();
    final phone = TextEditingController();
    final description = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, refresh) {
            return AlertDialog(
              title: const Text('ثبت آگهی جدید'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(
                        labelText: 'نوع آگهی',
                      ),
                      items: ['خرید', 'فروش'].map((v) {
                        return DropdownMenuItem(
                          value: v,
                          child: Text(v),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          refresh(() => type = v);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: product,
                      decoration: const InputDecoration(
                        labelText: 'نوع محصول',
                      ),
                      items: products.map((v) {
                        return DropdownMenuItem(
                          value: v,
                          child: Text(v),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          refresh(() => product = v);
                        }
                      },
                    ),
                    TextField(
                      controller: city,
                      decoration: const InputDecoration(
                        labelText: 'شهر',
                      ),
                    ),
                    TextField(
                      controller: quantity,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'مقدار به کیلوگرم',
                      ),
                    ),
                    TextField(
                      controller: price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'قیمت هر کیلوگرم',
                      ),
                    ),
                    TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'شماره تماس',
                      ),
                    ),
                    TextField(
                      controller: description,
                      decoration: const InputDecoration(
                        labelText: 'توضیحات',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('انصراف'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (city.text.trim().isEmpty ||
                        phone.text.trim().isEmpty ||
                        quantity.text.trim().isEmpty) {
                      showMessage(
                        'شهر، مقدار و شماره تماس را وارد کنید.',
                      );
                      return;
                    }

                    final amount =
                        double.tryParse(quantity.text.trim());

                    if (amount == null || amount <= 0) {
                      showMessage('مقدار واردشده معتبر نیست.');
                      return;
                    }

                    try {
                      await Supabase.instance.client
                          .from('listings')
                          .insert({
                        'user_id': Supabase.instance.client.auth
                            .currentUser!.id,
                        'type': type == 'خرید' ? 'buy' : 'sell',
                        'product': product,
                        'city': city.text.trim(),
                        'quantity_kg': amount,
                        'price_per_kg':
                            double.tryParse(price.text.trim()),
                        'contact_phone': phone.text.trim(),
                        'description': description.text.trim(),
                        'status': 'active',
                      });

                      if (!mounted) return;

                      Navigator.pop(ctx);
                      setState(() {});
                      showMessage('آگهی با موفقیت ثبت شد.');
                    } catch (e) {
                      showMessage('خطا در ثبت آگهی: $e');
                    }
                  },
                  child: const Text('ثبت آگهی'),
                ),
              ],
            );
          },
        );
      },
    );

    city.dispose();
    quantity.dispose();
    price.dispose();
    phone.dispose();
    description.dispose();
  }

  Widget listingCard(Map<String, dynamic> item) {
    final isBuy = item['type'] == 'buy';

    final product = item['product']?.toString() ?? 'محصول';
    final city = item['city']?.toString() ?? 'نامشخص';
    final quantity = item['quantity_kg']?.toString() ?? '0';
    final price = item['price_per_kg'];

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    product,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  label: Text(isBuy ? 'خریدار' : 'فروشنده'),
                  backgroundColor: isBuy
                      ? Colors.orange.shade100
                      : Colors.green.shade100,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('شهر: $city'),
            Text('مقدار: $quantity کیلوگرم'),
            Text(
              price == null
                  ? 'قیمت: توافقی'
                  : 'قیمت هر کیلوگرم: $price',
            ),
            if ((item['description'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  item['description'].toString(),
                ),
              ),
            if ((item['contact_phone'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'تماس: ${item['contact_phone']}',
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'بازار زعفران',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFF176B52),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              onPressed: () {
                setState(() {});
              },
              icon: const Icon(Icons.refresh),
              tooltip: 'بروزرسانی',
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: const Color(0xFFE8F5EF),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'خرید و فروش زعفران',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    connected
                        ? 'اتصال به پایگاه داده Supabase فعال است'
                        : 'نسخه آزمایشی؛ اتصال آنلاین تنظیم نشده است',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: ['همه', 'خرید', 'فروش'].map((v) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                      ),
                      child: ChoiceChip(
                        label: Center(child: Text(v)),
                        selected: filter == v,
                        onSelected: (selected) {
                          setState(() {
                            filter = v;
                          });
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: loadListings(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'خطا در دریافت آگهی‌ها:\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  final allItems = snapshot.data ?? [];

                  final items = allItems.where((item) {
                    if (filter == 'خرید') {
                      return item['type'] == 'buy';
                    }
                    if (filter == 'فروش') {
                      return item['type'] == 'sell';
                    }
                    return true;
                  }).toList();

                  if (items.isEmpty) {
                    return const Center(
                      child: Text('هنوز آگهی‌ای ثبت نشده است.'),
                    );
                  }

                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      return listingCard(items[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: addListing,
          backgroundColor: const Color(0xFF176B52),
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('ثبت آگهی'),
        ),
      ),
    );
  }
}
