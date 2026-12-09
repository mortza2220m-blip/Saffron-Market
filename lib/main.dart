import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final connected = supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
  if (connected) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  }
  runApp(SaffronApp(connected: connected));
}

class SaffronApp extends StatelessWidget {
  final bool connected;
  const SaffronApp({super.key, required this.connected});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'بازار زعفران',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B52)),
        fontFamily: 'Roboto',
      ),
      home: MarketHome(connected: connected),
    );
  }
}

class MarketHome extends StatefulWidget {
  final bool connected;
  const MarketHome({super.key, required this.connected});

  @override
  State<MarketHome> createState() => _MarketHomeState();
}

class _MarketHomeState extends State<MarketHome> {
  String filter = 'همه';
  final products = const [
    'گل زعفران',
    'زعفران خشک طبیعی',
    'زعفران نگین',
    'زعفران پوشال',
    'زعفران سفید',
    'زعفران نرمه',
  ];
  final List<Map<String, String>> demo = [
    {'type':'خرید','product':'گل زعفران','city':'قائنات','qty':'۵۰ کیلوگرم','price':'تماس بگیرید'},
    {'type':'فروش','product':'زعفران نگین','city':'تربت حیدریه','qty':'۲ کیلوگرم','price':'تماس بگیرید'},
    {'type':'فروش','product':'زعفران پوشال','city':'مشهد','qty':'۵ کیلوگرم','price':'تماس بگیرید'},
  ];

  Future<void> addListing() async {
    String type = 'فروش';
    String product = products.first;
    final city = TextEditingController();
    final quantity = TextEditingController();
    final phone = TextEditingController();
    final description = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('ثبت آگهی جدید'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: type, decoration: const InputDecoration(labelText: 'نوع آگهی'),
                items: ['خرید','فروش'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
                onChanged: (v)=>refresh(()=>type=v!),
              ),
              DropdownButtonFormField<String>(
                value: product, decoration: const InputDecoration(labelText: 'نوع محصول'),
                items: products.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
                onChanged: (v)=>refresh(()=>product=v!),
              ),
              TextField(controller: city, decoration: const InputDecoration(labelText: 'شهر')),
              TextField(controller: quantity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مقدار (کیلوگرم)')),
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'شماره تماس')),
              TextField(controller: description, decoration: const InputDecoration(labelText: 'توضیحات')),
            ]),
          ),
          actions: [
            TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text('انصراف')),
            FilledButton(onPressed: () async {
              if (city.text.trim().isEmpty || phone.text.trim().isEmpty) return;
              if (widget.connected) {
                try {
                  await Supabase.instance.client.from('listings').insert({
                    'type': type == 'خرید' ? 'buy' : 'sell',
                    'product': product,
                    'city': city.text.trim(),
                    'quantity_kg': double.tryParse(quantity.text.trim()) ?? 0,
                    'contact_phone': phone.text.trim(),
                    'description': description.text.trim(),
                    'status': 'active',
                  });
                } catch (_) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ثبت آنلاین انجام نشد؛ ورود کاربری و تنظیمات پایگاه داده هنوز لازم است.')));
                  return;
                }
              }
              if (mounted) {
                setState(() => demo.insert(0, {'type':type,'product':product,'city':city.text,'qty':'${quantity.text} کیلوگرم','price':'تماس بگیرید'}));
                Navigator.pop(ctx);
              }
            }, child: const Text('ثبت آگهی')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = demo.where((x)=>filter=='همه' || x['type']==filter).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('بازار زعفران', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: const Color(0xFF176B52),
          foregroundColor: Colors.white,
          actions: [IconButton(onPressed: addListing, icon: const Icon(Icons.add_circle_outline), tooltip: 'ثبت آگهی')],
        ),
        body: Column(children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.all(16),
            color: const Color(0xFFE8F5EF),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('خرید و فروش زعفران', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text(widget.connected ? 'اتصال پایگاه داده تنظیم شده است' : 'نسخه اولیه؛ اتصال آنلاین در مرحله بعد تنظیم می‌شود',
                style: const TextStyle(color: Colors.black87)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: ['همه','خرید','فروش'].map((v)=>Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(label: Center(child: Text(v)), selected: filter==v,
                  onSelected: (_)=>setState(()=>filter=v)),
              ),
            )).toList()),
          ),
          Expanded(child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final item = shown[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: const Color(0xFFE8F5EF),
                    child: Icon(item['type']=='خرید' ? Icons.shopping_bag_outlined : Icons.sell_outlined, color: const Color(0xFF176B52))),
                  title: Text('${item['type']} ${item['product']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${item['city']}  •  ${item['qty']}'),
                  trailing: Text(item['price']!, style: const TextStyle(fontSize: 11)),
                ),
              );
            },
          )),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: addListing, icon: const Icon(Icons.add), label: const Text('ثبت آگهی'),
          backgroundColor: const Color(0xFF176B52), foregroundColor: Colors.white,
        ),
      ),
    );
  }
}
