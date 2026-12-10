import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product.dart';
import '../viewmodels/store_view_model.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/settings.dart';
import 'admin_screen.dart';
void msg(BuildContext c,Object v){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('$v')));}
Future<void> act(BuildContext c,Future<void> Function() f)async{try{await f();}catch(e){msg(c,e);}}
void open(BuildContext c,StoreViewModel vm,Widget page){Navigator.of(c).push(MaterialPageRoute(builder:(_)=>ChangeNotifierProvider.value(value:vm,child:page)));}
Future<String?> pickPhoto()async{final file=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:900,maxHeight:900,imageQuality:70);if(file==null)return null;final bytes=await file.readAsBytes();if(bytes.length>250000)throw StateError('Image too large: choose JPG/PNG under 250 KB.');return base64Encode(bytes);}
Widget picture(String photo,String url,{BoxFit fit=BoxFit.contain}){final fallback=const Center(child:Icon(Icons.devices,size:44));try{if(photo.isNotEmpty)return Image.memory(base64Decode(photo),fit:fit,errorBuilder:(_,__,___)=>fallback);if(url.isNotEmpty)return Image.network(url,fit:fit,errorBuilder:(_,__,___)=>fallback);}catch(_){}return fallback;}
String statusText(BuildContext c,String s)=>switch(s){'pending'=>t(c,'Хүлээгдэж буй','Pending'),'confirmed'=>t(c,'Баталгаажсан','Confirmed'),'shipped'=>t(c,'Хүргэлтэд гарсан','Shipped'),'completed'=>t(c,'Дууссан','Completed'),'cancelled'=>t(c,'Цуцлагдсан','Cancelled'),_=>s};
String categoryText(BuildContext c,String s)=>switch(s){'Audio'=>t(c,'Чихэвч','Headphones'),'Утас'=>t(c,s,'Phones'),'Компьютер'=>t(c,s,'Computers'),'Дэлгэц'=>t(c,s,'Monitors'),'Дагалдах хэрэгсэл'=>t(c,s,'Accessories'),'Бүгд'=>t(c,s,'All'),_=>s};
String day(DateTime d)=>d.toIso8601String().substring(0,10);
class HomeScreen extends StatelessWidget{
 final User user;const HomeScreen({super.key,required this.user});
 @override Widget build(BuildContext c)=>ChangeNotifierProvider(create:(_)=>StoreViewModel(user),child:const Shell());
}
class Shell extends StatefulWidget{const Shell({super.key});@override State<Shell> createState()=>_ShellState();}
class _ShellState extends State<Shell>{int tab=0;String query='',cat='Бүгд',sort='all';
 @override Widget build(BuildContext c){final vm=c.watch<StoreViewModel>();final pages=[catalog(c,vm,false),catalog(c,vm,true),const CartPage(),const OrdersPage(),const ProfilePage()];return Scaffold(appBar:AppBar(title:const Row(children:[Icon(Icons.memory,color:Color(0xFF38BDF8)),SizedBox(width:8),Text('TECHSTORE',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1))]),actions:[IconButton(tooltip:t(c,'Мэдэгдэл','Notifications'),onPressed:()=>open(c,vm,const NotificationsPage()),icon:const Icon(Icons.notifications_outlined)),if(vm.admin)IconButton(tooltip:'Admin',onPressed:()=>open(c,vm,const AdminScreen()),icon:const Icon(Icons.admin_panel_settings))]),body:AnimatedSwitcher(duration:const Duration(milliseconds:220),child:KeyedSubtree(key:ValueKey(tab),child:pages[tab])),bottomNavigationBar:NavigationBar(selectedIndex:tab,labelBehavior:NavigationDestinationLabelBehavior.onlyShowSelected,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:[NavigationDestination(icon:const Icon(Icons.home_outlined),label:t(c,'Нүүр','Home')),NavigationDestination(icon:const Icon(Icons.favorite_border),label:t(c,'Дуртай','Saved')),NavigationDestination(icon:Badge(isLabelVisible:vm.count>0,label:Text('${vm.count}'),child:const Icon(Icons.shopping_cart_outlined)),label:t(c,'Сагс','Cart')),NavigationDestination(icon:const Icon(Icons.receipt_long),label:t(c,'Захиалга','Orders')),NavigationDestination(icon:const Icon(Icons.person_outline),label:t(c,'Профайл','Profile'))]));}
 Future<void> showFilters(BuildContext c) async {
  String draftCat = cat, draftSort = sort;
  final result = await showModalBottomSheet<(String, String)>(
   context: c, isScrollControlled: true, useSafeArea: true,
   showDragHandle: true,
   builder: (sheet) => StatefulBuilder(builder: (d, update) {
    final options = <String, String>{
     'all': t(d, 'Бүх бараа', 'All products'),
     'sale': t(d, 'Хямдралтай', 'On sale'),
     'best': t(d, 'Их борлуулалт', 'Best sellers'),
     'price_up': t(d, 'Үнэ өсөхөөр', 'Price: low to high'),
     'price_down': t(d, 'Үнэ буурахаар', 'Price: high to low'),
    };
    return SafeArea(top: false, child: SingleChildScrollView(
     padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
     child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [Expanded(child: Text(t(d, 'Шүүлтүүр', 'Filters'), style: Theme.of(d).textTheme.titleLarge)), IconButton(onPressed: () => Navigator.pop(d), icon: const Icon(Icons.close))]),
      const SizedBox(height: 12),
      Text(t(d, 'Барааны ангилал', 'Category'), style: Theme.of(d).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 4, children: ['Бүгд', ...categories].map((x) => ChoiceChip(label: Text(categoryText(d, x)), selected: x == draftCat, onSelected: (_) => update(() => draftCat = x))).toList()),
      const Divider(height: 28),
      Text(t(d, 'Харагдах дараалал, шүүлт', 'Sort and filter'), style: Theme.of(d).textTheme.titleMedium),
      for (final entry in options.entries) ListTile(
       contentPadding: EdgeInsets.zero, dense: true,
       leading: Icon(draftSort == entry.key ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: draftSort == entry.key ? Theme.of(d).colorScheme.primary : null),
       title: Text(entry.value), onTap: () => update(() => draftSort = entry.key),
      ),
      const SizedBox(height: 12),
      Row(children: [OutlinedButton(onPressed: () => update(() { draftCat = 'Бүгд'; draftSort = 'all'; }), child: Text(t(d, 'Цэвэрлэх', 'Reset'))), const SizedBox(width: 10), Expanded(child: FilledButton(onPressed: () => Navigator.pop(d, (draftCat, draftSort)), child: Text(t(d, 'Хэрэглэх', 'Apply'))))]),
     ]),
    ));
   }),
  );
  if (result != null && mounted) setState(() { cat = result.$1; sort = result.$2; });
 }
 String sortLabel(BuildContext c) => switch (sort) {
  'sale' => t(c, 'Хямдралтай', 'On sale'),
  'best' => t(c, 'Их борлуулалт', 'Best sellers'),
  'price_up' => t(c, 'Үнэ өсөхөөр', 'Price: low to high'),
  'price_down' => t(c, 'Үнэ буурахаар', 'Price: high to low'),
  _ => t(c, 'Бүх бараа', 'All products'),
 };
 Widget catalog(BuildContext c, StoreViewModel vm, bool fav) {
  final items = vm.products.where((p) => !p.archived && (!fav || vm.favorites.contains(p.id)) && (fav || cat == 'Бүгд' || p.category == cat) && (fav || '${p.name} ${p.description}'.toLowerCase().contains(query.toLowerCase())) && (fav || sort != 'sale' || p.oldPrice > p.price)).toList();
  if (!fav) {
   if (sort == 'best') { items.sort((a,b) { final n = sold(vm,b.id).compareTo(sold(vm,a.id)); return n == 0 ? a.name.compareTo(b.name) : n; }); }
   if (sort == 'price_up') { items.sort((a,b) => a.price.compareTo(b.price)); }
   if (sort == 'price_down') { items.sort((a,b) => b.price.compareTo(a.price)); }
  }
  final active = cat != 'Бүгд' || sort != 'all';
  return ListView(padding: const EdgeInsets.all(12), children: [
   if (!fav) ...[
    Row(children: [
     Expanded(child: TextFormField(initialValue: query, onChanged: (v) => setState(() => query = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t(c, 'Бараа хайх', 'Search products')))),
     const SizedBox(width: 8),
     FilledButton.tonalIcon(onPressed: () => showFilters(c), icon: const Icon(Icons.tune), label: Text(t(c, 'Шүүлтүүр', 'Filters'))),
    ]),
    const SizedBox(height: 12),
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF164879), Color(0xFF0A223C)]), borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.memory, size: 36, color: Color(0xFF7DD3FC)), const SizedBox(height: 12), const Text('Upgrade your tech.', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)), Text(t(c, 'Шинэ технологи. Шинэ боломж.', 'New technology. New possibilities.'), style: const TextStyle(color: Colors.white70))])),
    const SizedBox(height: 8),
    Row(children: [Expanded(child: Text('${cat == 'Бүгд' ? t(c, 'Бүх ангилал', 'All categories') : categoryText(c, cat)} · ${sortLabel(c)}', style: Theme.of(c).textTheme.bodySmall)), if (active) IconButton(tooltip: t(c, 'Шүүлтүүр цэвэрлэх', 'Clear filters'), onPressed: () => setState(() { cat = 'Бүгд'; sort = 'all'; }), icon: const Icon(Icons.close, size: 18))]),
    const SizedBox(height: 8),
    Text(t(c, 'Бараа бүтээгдэхүүн', 'Products'), style: Theme.of(c).textTheme.titleLarge),
   ],
   if (vm.error != null) Text(vm.error!, style: const TextStyle(color: Colors.redAccent)),
   if (vm.loading) const Center(child: CircularProgressIndicator()) else if (items.isEmpty) Text(t(c,'Бараа олдсонгүй','No products')) else GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, mainAxisExtent: 255, crossAxisSpacing: 8, mainAxisSpacing: 8), itemCount: items.length, itemBuilder: (c,i) => ProductCard(p: items[i])),
  ]);
 }
 int sold(StoreViewModel vm,String id)=>number(vm.sales[id]);
}
class ProductCard extends StatelessWidget{final Product p;const ProductCard({super.key,required this.p});@override Widget build(BuildContext c){final vm=c.watch<StoreViewModel>();return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>open(c,vm,DetailPage(id:p.id)),child:Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Stack(fit:StackFit.expand,children:[picture(p.photo,p.image),Positioned(top:0,right:0,child:IconButton(onPressed:()=>act(c,()=>vm.favorite(p)),icon:Icon(vm.favorites.contains(p.id)?Icons.favorite:Icons.favorite_border,color:Colors.pinkAccent))),if(p.oldPrice>p.price)Positioned(left:0,top:0,child:Chip(label:Text('-${((1-p.price/p.oldPrice)*100).round()}%')))])),Text(p.name,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold)),if(p.oldPrice>p.price)Text(money(p.oldPrice),style:const TextStyle(decoration:TextDecoration.lineThrough,fontSize:11)),Text(money(p.price),style:TextStyle(color:Theme.of(c).colorScheme.primary,fontWeight:FontWeight.bold)),Text('★ ${vm.rating(p.id).toStringAsFixed(1)} · ${p.stock} ${t(c,'ш','pcs')}'),Row(children:[Expanded(child:IconButton(tooltip:t(c,'Шууд худалдан авах','Buy now'),padding:EdgeInsets.zero,onPressed:p.stock<1||vm.busy?null:()=>open(c,vm,CheckoutPage(directItems:{p.id:1})),icon:const Icon(Icons.bolt))),Expanded(child:IconButton(tooltip:t(c,'Сагсанд нэмэх','Add to cart'),padding:EdgeInsets.zero,onPressed:p.stock<1||vm.busy?null:()=>msg(c,vm.add(p)?nowText(c,'Сагсанд нэмлээ','Added'):nowText(c,'Үлдэгдэл хүрэхгүй','Stock unavailable')),icon:const Icon(Icons.add_shopping_cart)))])]))));}}
class DetailPage extends StatefulWidget {
 final String id;
 const DetailPage({super.key,required this.id});
 @override State<DetailPage> createState()=>_DetailPageState();
}
class _DetailPageState extends State<DetailPage> {
 int quantity=1;
 @override Widget build(BuildContext c){
  final vm=c.watch<StoreViewModel>();
  final p=vm.product(widget.id);
  if(p==null)return Scaffold(appBar:AppBar(title:Text(t(c,'Дэлгэрэнгүй','Details'))),body:Center(child:Text(t(c,'Бараа олдсонгүй','Not found'))));
  final qty=quantity.clamp(1,p.stock>0?p.stock:1).toInt();
  final unavailable=p.archived||p.stock<1||vm.busy;
  return Scaffold(
   appBar:AppBar(title:Text(t(c,'Барааны дэлгэрэнгүй','Product details'))),
   body:ListView(padding:const EdgeInsets.all(16),children:[
    SizedBox(height:250,child:picture(p.photo,p.image)),
    const SizedBox(height:12),
    Text(p.name,style:Theme.of(c).textTheme.headlineSmall),
    if(p.oldPrice>p.price)Text(money(p.oldPrice),style:const TextStyle(decoration:TextDecoration.lineThrough)),
    Text(money(p.price),style:Theme.of(c).textTheme.headlineSmall?.copyWith(color:Theme.of(c).colorScheme.primary,fontWeight:FontWeight.bold)),
    Text('${t(c,'Үлдэгдэл','Stock')}: ${p.stock}'),
    const SizedBox(height:12),Text(p.description),
    const Divider(height:28),
    Row(children:[Expanded(child:Text(t(c,'Тоо ширхэг','Quantity'))),
     IconButton.outlined(onPressed:unavailable||qty<=1?null:()=>setState(()=>quantity=qty-1),icon:const Icon(Icons.remove)),
     SizedBox(width:38,child:Text('$qty',textAlign:TextAlign.center,style:Theme.of(c).textTheme.titleMedium)),
     IconButton.outlined(onPressed:unavailable||qty>=p.stock?null:()=>setState(()=>quantity=qty+1),icon:const Icon(Icons.add)),
    ]),
    const Divider(height:28),
    Row(children:[Expanded(child:Text(t(c,'Нийт үнэ','Subtotal'))),Text(money(p.price*qty),style:Theme.of(c).textTheme.titleLarge)]),
    const SizedBox(height:14),
    FilledButton.icon(onPressed:unavailable?null:()=>open(c,vm,CheckoutPage(directItems:{p.id:qty})),icon:const Icon(Icons.bolt),label:Text(t(c,'Шууд худалдан авах','Buy now'))),
    OutlinedButton.icon(onPressed:unavailable?null:(){
     if(vm.add(p,quantity:qty)){
      msg(c,nowText(c,'Сагсанд нэмлээ','Added to cart'));
      Navigator.of(c).pop();
     }else{msg(c,nowText(c,'Үлдэгдэл хүрэхгүй','Stock unavailable'));}
    },icon:const Icon(Icons.add_shopping_cart),label:Text(t(c,'Сагсанд нэмэх','Add to cart'))),
    const Divider(),Text('★ ${vm.rating(widget.id).toStringAsFixed(1)} (${vm.productReviews(widget.id).length})'),
    if(!vm.user.isAnonymous)OutlinedButton(onPressed:()=>open(c,vm,ReviewPage(id:widget.id)),child:Text(t(c,'Үнэлгээ бичих','Write a review'))),
    for(final e in vm.productReviews(widget.id).values)Card(child:ListTile(title:Text('${asMap(e)['name']??''} · ★ ${asMap(e)['rating']}'),subtitle:Text('${asMap(e)['comment']??''}'))),
   ]),
  );
 }
}
class ReviewPage extends StatefulWidget{final String id;const ReviewPage({super.key,required this.id});@override State<ReviewPage> createState()=>_ReviewPageState();}
class _ReviewPageState extends State<ReviewPage>{int rating=5;final text=TextEditingController();bool busy=false;@override void dispose(){text.dispose();super.dispose();}@override Widget build(BuildContext c){final vm=c.watch<StoreViewModel>();return Scaffold(appBar:AppBar(title:Text(t(c,'Үнэлгээ','Review'))),body:ListView(padding:const EdgeInsets.all(16),children:[Row(mainAxisAlignment:MainAxisAlignment.center,children:List.generate(5,(i)=>IconButton(onPressed:()=>setState(()=>rating=i+1),icon:Icon(i<rating?Icons.star:Icons.star_border,color:Colors.amber)))),TextField(controller:text,maxLength:500,maxLines:4,decoration:InputDecoration(labelText:t(c,'Сэтгэгдэл','Comment'))),FilledButton(onPressed:busy?null:()async{setState(()=>busy=true);await act(c,()async{await vm.service.review(vm.user.uid,widget.id,rating,text.text.trim(),'${vm.profile['name']??vm.user.displayName??'TechStore user'}');if(c.mounted)Navigator.pop(c);});if(mounted)setState(()=>busy=false);},child:Text(t(c,'Хадгалах','Save')))]));}}

class CartPage extends StatelessWidget{const CartPage({super.key});@override Widget build(BuildContext c){final vm=c.watch<StoreViewModel>();return ListView(padding:const EdgeInsets.all(14),children:[Text(t(c,'Миний сагс','My cart'),style:Theme.of(c).textTheme.headlineSmall),if(vm.cart.isEmpty)Text(t(c,'Сагс хоосон','Cart empty')),for(final e in vm.cart.entries)Card(child:ListTile(title:Text(vm.product(e.key)?.name??'Removed product'),subtitle:Text(money((vm.product(e.key)?.price??0)*e.value)),trailing:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(onPressed:vm.busy?null:()=>vm.minus(e.key),icon:const Icon(Icons.remove)),Text('${e.value}'),IconButton(onPressed:vm.busy||vm.product(e.key)==null?null:()=>vm.add(vm.product(e.key)!),icon:const Icon(Icons.add))]))),const SizedBox(height:16),Text('${t(c,'Нийт үнэ','Subtotal')}: ${money(vm.total)}',style:Theme.of(c).textTheme.titleLarge),FilledButton(onPressed:vm.cart.isEmpty||vm.busy?null:()=>open(c,vm,const CheckoutPage()),child:Text(t(c,'Захиалах','Checkout')))]);}}
class CheckoutPage extends StatefulWidget {
 final Map<String,int>? directItems;
 const CheckoutPage({super.key,this.directItems});
 @override State<CheckoutPage> createState()=>_CheckoutPageState();
}
class _CheckoutPageState extends State<CheckoutPage>{
 final form=GlobalKey<FormState>();
 final address=TextEditingController(),phone=TextEditingController(),coupon=TextEditingController();
 bool accepted=false;
 @override void dispose(){address.dispose();phone.dispose();coupon.dispose();super.dispose();}
 @override Widget build(BuildContext c){
  final vm=c.watch<StoreViewModel>();
  final items=widget.directItems??vm.cart;
  final direct=widget.directItems!=null;
  final subtotal=vm.subtotalFor(items);
  final discount=coupon.text.trim().toUpperCase()=='TECH10'?subtotal~/10:0;
  final validStock=items.isNotEmpty&&items.entries.every((e){final p=vm.product(e.key);return p!=null&&!p.archived&&e.value>0&&p.stock>=e.value;});
  return Scaffold(appBar:AppBar(title:Text(direct?t(c,'Шууд худалдан авах','Buy now'):t(c,'Хүргэлт, төлбөр','Delivery & payment'))),
   body:Form(key:form,child:ListView(padding:const EdgeInsets.all(16),children:[
    Text(t(c,'Захиалгын мэдээлэл','Order summary'),style:Theme.of(c).textTheme.titleLarge),
    for(final e in items.entries) Card(child:ListTile(
     leading:SizedBox(width:48,height:48,child:picture(vm.product(e.key)?.photo??'',vm.product(e.key)?.image??'')),
     title:Text(vm.product(e.key)?.name??t(c,'Бараа олдсонгүй','Product unavailable')),
     subtitle:Text('${t(c,'Тоо','Qty')}: ${e.value}'),
     trailing:Text(money((vm.product(e.key)?.price??0)*e.value)),
    )),
    if(direct)Text(t(c,'Өмнөх сагсны бараа өөрчлөгдөхгүй.','Your existing cart stays unchanged.')),
    if(!validStock)Text(t(c,'Барааны үлдэгдэл хүрэлцэхгүй байна.','Stock unavailable.')),
    const SizedBox(height:16),
    TextFormField(controller:address,maxLength:500,decoration:InputDecoration(labelText:t(c,'Хүргэлтийн хаяг','Delivery address')),validator:(v)=>(v??'').trim().isEmpty?'Required':null),
    TextFormField(controller:phone,maxLength:20,keyboardType:TextInputType.phone,decoration:InputDecoration(labelText:t(c,'Утасны дугаар','Phone')),validator:(v)=>RegExp(r'^\+?[0-9]{8,15}$').hasMatch((v??'').trim())?null:'8–15 digits'),
    TextFormField(controller:coupon,maxLength:20,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:t(c,'Купон код','Coupon'),hintText:'TECH10'),validator:(v)=>(v??'').trim().isEmpty||(v??'').trim().toUpperCase()=='TECH10'?null:'Invalid coupon'),
    Text('${t(c,'Барааны үнэ','Subtotal')}: ${money(subtotal)}'),
    Text('${t(c,'Хөнгөлөлт','Discount')}: ${money(discount)}'),
    Text('${t(c,'Тооцоолсон дүн','Estimated total')}: ${money(subtotal-discount)}',style:Theme.of(c).textTheme.titleLarge),
    const SizedBox(height:12),
    Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
     Container(color:Colors.white,padding:const EdgeInsets.all(8),child:QrImageView(data:'TECHSTORE-DEMO-NOT-A-PAYMENT:${subtotal-discount}',size:110)),
     const Text('QPay DEMO',style:TextStyle(fontWeight:FontWeight.bold)),
     Text(t(c,'Туршилтын дэлгэц. Бодит төлбөр хийгдэхгүй. Үнэ, үлдэгдлийг админ баталгаажуулна.','Demo only. No real payment. Admin verifies price and stock.')),
     CheckboxListTile(value:accepted,onChanged:vm.busy?null:(v)=>setState(()=>accepted=v??false),title:Text(t(c,'Туршилтын захиалгыг зөвшөөрөх','Accept demo order'))),
    ]))),
    if(vm.blocked||vm.user.isAnonymous)Text(t(c,'Энэ эрхээр захиалах боломжгүй','Account cannot order')),
    FilledButton(onPressed:!accepted||!validStock||vm.busy||vm.blocked||vm.user.isAnonymous?null:()async{
     if(!form.currentState!.validate())return;
     await act(c,()async{
      final id=await vm.checkout(address.text.trim(),phone.text.trim(),coupon.text.trim().toUpperCase(),directItems:widget.directItems);
      if(c.mounted)Navigator.of(c).pushReplacement(MaterialPageRoute(builder:(_)=>ReceiptPage(id:id,uid:vm.user.uid)));
     });
    },child:Text(vm.busy?'...':t(c,'Захиалга илгээх','Place demo order'))),
   ])),
  );
 }
}
class ReceiptPage extends StatelessWidget{final String id,uid;const ReceiptPage({super.key,required this.id,required this.uid});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(t(c,'Захиалгын баримт','Order receipt'))),body:ListView(padding:const EdgeInsets.all(24),children:[const Icon(Icons.check_circle,color:Colors.green,size:60),Text(t(c,'Захиалгын дугаар','Order ID'),textAlign:TextAlign.center),Center(child:Container(color:Colors.white,padding:const EdgeInsets.all(12),child:QrImageView(data:'TechStore:$uid:$id',size:180))),SelectableText(id,textAlign:TextAlign.center),Text(t(c,'Төлбөрийн баталгаа биш','Not a payment confirmation'),textAlign:TextAlign.center)]));}
Future<bool> confirmDeleteOrder(BuildContext c,StoreViewModel vm,ShopOrder o) async {
 if(!vm.admin||vm.isDeleting(o))return false;
 final ok=await showDialog<bool>(context:c,builder:(d)=>AlertDialog(
  title:Text(t(d,'Захиалга бүрмөсөн устгах уу?','Permanently delete order?')),
  content:Text(t(d,'Захиалга админ болон хэрэглэгчийн түүхээс устах бөгөөд буцаах боломжгүй.','This removes the order from both admin and customer history. It cannot be undone.')+
   (o.status=='confirmed'&&o.data['reserved']==true?'\n\n${t(d,'Нөөцөлсөн барааны үлдэгдэл буцааж нэмэгдэнэ.','Reserved stock will be restored.')}':
   o.status=='completed'?'\n\n${t(d,'Борлуулалтын тайлангаас хасагдана. Барааны үлдэгдэл өөрчлөгдөхгүй.','It will be removed from sales reports. Stock will not change.')}':
   o.status=='shipped'?'\n\n${t(d,'Хүргэлтэд гарсан барааны үлдэгдэл өөрчлөгдөхгүй.','Shipped stock will not be restored.')}':'')),
  actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:Text(t(d,'Болих','Cancel'))),FilledButton(style:FilledButton.styleFrom(backgroundColor:Theme.of(d).colorScheme.error,foregroundColor:Theme.of(d).colorScheme.onError),onPressed:()=>Navigator.pop(d,true),child:Text(t(d,'Устгах','Delete')))],
 ));
 if(ok!=true||!c.mounted)return false;
 try{await vm.deleteOrder(o);if(c.mounted)msg(c,nowText(c,'Захиалга устгагдлаа','Order deleted'));return true;}
 catch(e){if(c.mounted)msg(c,e);return false;}
}
class OrdersPage extends StatelessWidget {
 final bool admin;
 const OrdersPage({super.key,this.admin=false});
 @override Widget build(BuildContext c){
  final vm=c.watch<StoreViewModel>();
  final list=admin?vm.allOrders:vm.orders;
  final loading=admin?vm.adminOrdersLoading:vm.ordersLoading;
  final error=admin?vm.adminOrdersError:vm.ordersError;
  String customer(ShopOrder o){final p=asMap(vm.users[o.uid]);final email='${p['email']??''}';return email.isNotEmpty?email:o.uid;}
  return ListView(padding:const EdgeInsets.all(12),children:[
   Row(children:[Expanded(child:Text(admin?t(c,'Бүх хэрэглэгчийн захиалга','All customer orders'):t(c,'Миний захиалга','My orders'),style:Theme.of(c).textTheme.headlineSmall)),IconButton(tooltip:t(c,'Дахин ачаалах','Refresh'),onPressed:()=>vm.refreshOrders(admin),icon:const Icon(Icons.refresh))]),
   if(admin) Text('${t(c,'Нийт захиалга','Total orders')}: ${list.length}'),
   if(loading) const LinearProgressIndicator(),
   if(error!=null) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(t(c,'Захиалга уншихад алдаа гарлаа','Could not read orders'),style:TextStyle(color:Theme.of(c).colorScheme.error)),
    SelectableText(error),
    OutlinedButton.icon(onPressed:()=>vm.refreshOrders(admin),icon:const Icon(Icons.refresh),label:Text(t(c,'Дахин ачаалах','Retry'))),
   ]))),
   if(list.isEmpty&&!loading&&error==null) Text(t(c,'Захиалга байхгүй','No orders')),
   for(final o in list) Card(child:ListTile(
    title:Text('${statusText(c,o.status)} · ${day(o.created)}'),
    subtitle:Text('${o.priced?money(o.total):t(c,'Үнэ баталгаажаагүй','Price not confirmed')}\n${o.id}${admin?'\n${customer(o)}':''}'),
    isThreeLine:admin,
    trailing:admin?IconButton(tooltip:t(c,'Захиалга устгах','Delete order'),onPressed:vm.isDeleting(o)?null:()=>confirmDeleteOrder(c,vm,o),icon:Icon(Icons.delete_outline,color:Theme.of(c).colorScheme.error)):const Icon(Icons.chevron_right),onTap:()=>open(c,vm,OrderPage(uid:o.uid,id:o.id,admin:admin)),
   )),
  ]);
 }
}
class OrderPage extends StatefulWidget{final String uid,id;final bool admin;const OrderPage({super.key,required this.uid,required this.id,required this.admin});@override State<OrderPage> createState()=>_OrderPageState();}
class _OrderPageState extends State<OrderPage>{bool busy=false;@override Widget build(BuildContext c){final vm=c.watch<StoreViewModel>();final list=widget.admin?vm.allOrders:vm.orders;final found=list.where((o)=>o.id==widget.id&&o.uid==widget.uid);if(found.isEmpty)return Scaffold(appBar:AppBar(title:Text(t(c,'Захиалга','Order'))),body:Center(child:Text(t(c,'Захиалга байхгүй эсвэл устгагдсан','Order not found or deleted'))));final o=found.first;final steps=['pending','confirmed','shipped','completed'];final current=steps.indexOf(o.status);final next=widget.admin?switch(o.status){'pending'=>['confirmed','cancelled'],'confirmed'=>['shipped','cancelled'],'shipped'=>['completed'],_=> <String>[]}:o.status=='pending'?['cancelled']:<String>[];return Scaffold(appBar:AppBar(title:Text(t(c,'Захиалгын явц','Order tracking')),actions:[if(widget.admin)IconButton(tooltip:t(c,'Захиалга устгах','Delete order'),onPressed:busy||vm.isDeleting(o)?null:()async{final deleted=await confirmDeleteOrder(c,vm,o);if(deleted&&c.mounted&&ModalRoute.of(c)?.isCurrent==true)Navigator.of(c).pop();},icon:Icon(Icons.delete_outline,color:Theme.of(c).colorScheme.error))]),body:ListView(padding:const EdgeInsets.all(14),children:[Text(statusText(c,o.status),style:Theme.of(c).textTheme.headlineSmall),if(current>=0)for(int i=0;i<steps.length;i++)ListTile(leading:Icon(i<=current?Icons.check_circle:Icons.circle_outlined,color:i<=current?Colors.green:null),title:Text(statusText(c,steps[i]))),Text('${t(c,'Хаяг','Address')}: ${o.data['address']??'—'}'),Text('${t(c,'Утас','Phone')}: ${o.data['phone']??'—'}'),for(final e in o.items.entries)ListTile(title:Text('${asMap(o.lines[e.key])['name']??vm.product(e.key)?.name??e.key}'),trailing:Text('×${e.value}')),Text(o.priced?money(o.total):t(c,'Үнэ баталгаажаагүй','Price not confirmed')),OutlinedButton(onPressed:()=>Navigator.of(c).push(MaterialPageRoute(builder:(_)=>ReceiptPage(id:o.id,uid:o.uid))),child:const Text('QR')),for(final n in next)FilledButton(onPressed:busy||vm.isDeleting(o)?null:()async{final ok=await showDialog<bool>(context:c,builder:(d)=>AlertDialog(title:Text(statusText(d,n)),content:Text(t(d,'Үйлдлийг баталгаажуулах уу?','Confirm action?')),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('No')),TextButton(onPressed:()=>Navigator.pop(d,true),child:const Text('OK'))]));if(ok!=true||!mounted)return;setState(()=>busy=true);await act(c,()async{if(widget.admin){await vm.service.transition(o,n);}else{await vm.service.cancelPending(o.uid,o.id);}});if(mounted)setState(()=>busy=false);},child:Text(statusText(c,n)))]));}}
class ProfilePage extends StatelessWidget{const ProfilePage({super.key});@override Widget build(BuildContext c){final vm=c.watch<StoreViewModel>();final s=c.watch<Settings>();final photo='${vm.profile['photo']??''}';return ListView(padding:const EdgeInsets.all(16),children:[Center(child:ClipOval(child:SizedBox(width:85,height:85,child:photo.isEmpty?const Icon(Icons.account_circle,size:85):picture(photo,'',fit:BoxFit.cover)))),Center(child:Text('${vm.profile['name']??vm.user.email??vm.user.phoneNumber??'Guest'}')),if(!vm.user.isAnonymous)OutlinedButton.icon(onPressed:()=>open(c,vm,const ProfileEdit()),icon:const Icon(Icons.edit),label:Text(t(c,'Профайл засах','Edit profile'))),SwitchListTile(title:Text(t(c,'Харанхуй горим','Dark mode')),value:s.dark,onChanged:s.setDark),SwitchListTile(title:const Text('English / Монгол'),value:s.english,onChanged:s.setEnglish),OutlinedButton.icon(onPressed:()=>open(c,vm,const NotificationsPage()),icon:const Icon(Icons.notifications),label:Text(t(c,'Мэдэгдэл','Notifications'))),OutlinedButton.icon(onPressed:()=>c.read<AuthViewModel>().logout(),icon:const Icon(Icons.logout),label:Text(t(c,'Гарах','Sign out')))]);}}
class ProfileEdit extends StatefulWidget{const ProfileEdit({super.key});@override State<ProfileEdit> createState()=>_ProfileEditState();}
class _ProfileEditState extends State<ProfileEdit>{late final TextEditingController name;String photo='';bool busy=false;@override void initState(){super.initState();final p=context.read<StoreViewModel>().profile;name=TextEditingController(text:'${p['name']??''}');photo='${p['photo']??''}';}@override void dispose(){name.dispose();super.dispose();}@override Widget build(BuildContext c){final vm=c.watch<StoreViewModel>();return Scaffold(appBar:AppBar(title:Text(t(c,'Профайл','Profile'))),body:ListView(padding:const EdgeInsets.all(16),children:[SizedBox(height:120,child:picture(photo,'')),OutlinedButton(onPressed:busy?null:()=>act(c,()async{final v=await pickPhoto();if(v!=null&&mounted)setState(()=>photo=v);}),child:Text(t(c,'Зураг сонгох','Choose photo'))),TextButton(onPressed:()=>setState(()=>photo=''),child:Text(t(c,'Зураг арилгах','Remove photo'))),TextField(controller:name,maxLength:100,decoration:InputDecoration(labelText:t(c,'Нэр','Name'))),FilledButton(onPressed:busy?null:()async{setState(()=>busy=true);await act(c,()async{await vm.service.profile(vm.user.uid,{'name':name.text.trim(),'photo':photo});if(c.mounted)Navigator.pop(c);});if(mounted)setState(()=>busy=false);},child:Text(t(c,'Хадгалах','Save')))]));}}
class NotificationsPage extends StatefulWidget {
 const NotificationsPage({super.key});
 @override State<NotificationsPage> createState()=>_NotificationsPageState();
}
class _NotificationsPageState extends State<NotificationsPage> {
 bool saving=false;
 String orderKey(ShopOrder o)=>'order:${o.uid}:${o.id}:${o.status}:${o.data['updatedAt']??o.data['createdAt']??0}';
 String stockKey(Product p)=>'stock:${p.id}:${p.stock}';
 Future<void> dismiss(BuildContext c,String key,Iterable<String> ids) async {
  if(saving)return;
  final prefs=c.read<Settings>().prefs;
  final hidden=(prefs.getStringList(key)??<String>[]).toSet()..addAll(ids);
  setState(()=>saving=true);
  try{
   if(!await prefs.setStringList(key,hidden.toList()))throw StateError('Could not save notification settings');
  }catch(e){if(c.mounted)msg(c,e);}
  finally{if(mounted)setState(()=>saving=false);}
 }
 @override Widget build(BuildContext c){
  final vm=c.watch<StoreViewModel>();final prefs=c.watch<Settings>().prefs;
  final key='dismissed_notifications_v1_${vm.user.uid}';
  final hidden=(prefs.getStringList(key)??<String>[]).toSet();
  final orders=vm.orders.where((o)=>!hidden.contains(orderKey(o))).toList();
  final low=vm.admin?vm.products.where((p)=>!p.archived&&p.stock<=3&&!hidden.contains(stockKey(p))).toList():<Product>[];
  final ids=[...orders.map(orderKey),...low.map(stockKey)];
  return Scaffold(appBar:AppBar(title:Text(t(c,'Мэдэгдэл','Notifications')),actions:[
   IconButton(tooltip:t(c,'Бүх мэдэгдэл устгах','Clear all notifications'),onPressed:saving||ids.isEmpty?null:()async{
    final ok=await showDialog<bool>(context:c,builder:(d)=>AlertDialog(title:Text(t(d,'Бүх мэдэгдлийг устгах уу?','Clear all notifications?')),content:Text(t(d,'Захиалга болон барааны мэдээлэл устахгүй.','Orders and products will not be deleted.')),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:Text(t(d,'Болих','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(d,true),child:Text(t(d,'Устгах','Clear')))]));
    if(ok==true&&c.mounted)await dismiss(c,key,ids);
   },icon:const Icon(Icons.delete_sweep_outlined))]),
   body:ListView(padding:const EdgeInsets.all(12),children:[
    if(saving)const LinearProgressIndicator(),
    if(ids.isEmpty)Padding(padding:const EdgeInsets.all(40),child:Column(children:[const Icon(Icons.notifications_none,size:52),const SizedBox(height:12),Text(t(c,'Шинэ мэдэгдэл байхгүй','No new notifications'))])),
    for(final o in orders)Card(child:ListTile(leading:const Icon(Icons.notifications),title:Text(statusText(c,o.status)),subtitle:Text(o.id),onTap:()=>open(c,vm,OrderPage(uid:o.uid,id:o.id,admin:false)),trailing:IconButton(tooltip:t(c,'Мэдэгдэл устгах','Dismiss notification'),onPressed:saving?null:()=>dismiss(c,key,[orderKey(o)]),icon:const Icon(Icons.close)))),
    for(final p in low)Card(child:ListTile(leading:const Icon(Icons.warning_amber,color:Colors.orange),title:Text(p.name),subtitle:Text('${t(c,'Үлдэгдэл бага','Low stock')}: ${p.stock}'),trailing:IconButton(tooltip:t(c,'Мэдэгдэл устгах','Dismiss notification'),onPressed:saving?null:()=>dismiss(c,key,[stockKey(p)]),icon:const Icon(Icons.close)))),
   ]));
 }
}
