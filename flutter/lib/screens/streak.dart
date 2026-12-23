import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/come_follow_me.dart';

class Streak {
  int length = 0, available = 0, earned = 0;
  final frozen = <int>[];
  Streak(Set<int> days, int today, [List<int> purchases = const []]) {
    final events = {...days, ...purchases}.where((d) => d <= today).toList()..sort();
    int? last;
    for (final day in events) {
      if (last != null) _gap(last + 1, day);
      available += purchases.where((p) => p == day).length;
      if (days.contains(day) && ++length % 30 == 0) {
        earned++;
        available++;
      }
      last = day;
      if (!days.contains(day) && day < today) _gap(day, day + 1);
    }
    if (last != null) _gap(last + 1, today);
  }
  void _gap(int from, int until) {
    for (var i = from; i < until && length > 0; i++) {
      if (available == 0) { length = 0; break; }
      frozen.add(i);
      available--;
    }
  }
}

// Enable only on the Play testing track with the consumable configured.
const billingEnabled = bool.fromEnvironment('PLAY_FREEZES');
const productId = 'streak_freeze_1';

class FreezeStore extends ChangeNotifier {
  FreezeStore._(this.prefs, this.profile) {
    if (billingEnabled) _connect();
  }

  /// The grant marker also records the date the credit became available.
  /// One dated event, rather than a mutable balance, is essential: rebuilding
  /// a streak can consume the credit without ever deleting the grant marker.
  static String starterKey(String profile) => 'freeze.starter.v1.$profile';

  // SharedPreferences updates its in-process cache before the native write
  // completes. Concurrent openings of the Study tab/connections must wait for
  // the same durable write, and a failed write must not look like a grant.
  static final _pending = Expando<Map<String, Future<int?>>>();
  static final _unconfirmed = Expando<Map<String, int>>();

  static Future<FreezeStore> load(
    SharedPreferences prefs,
    String profile, {
    required int today,
  }) async {
    await _ensureStarter(prefs, profile, today);
    return FreezeStore._(prefs, profile);
  }

  static Future<int?> _ensureStarter(
    SharedPreferences prefs, String profile, int today,
  ) {
    final key = starterKey(profile);
    final pending = _pending[prefs] ??= {};
    final current = pending[key];
    if (current != null) return current;
    final unconfirmed = _unconfirmed[prefs] ??= {};
    final retryDay = unconfirmed[key];
    final stored = prefs.get(key);
    // Do not recreate a corrupt existing marker: its presence is a legacy
    // grant tombstone, and refilling it could give a second free credit.
    if (retryDay == null && stored != null) {
      return Future.value(stored is int && stored >= 0 ? stored : null);
    }
    final day = retryDay ?? today;
    unconfirmed[key] = day;
    final write = _saveStarter(prefs, key, day, unconfirmed);
    pending[key] = write;
    return write.whenComplete(() { pending.remove(key); });
  }

  static Future<int?> _saveStarter(SharedPreferences prefs, String key,
      int day, Map<String, int> unconfirmed) async {
    try {
      if (await prefs.setInt(key, day)) {
        unconfirmed.remove(key);
        return day;
      }
    } catch (_) {
      // No credit until the marker is confirmed. Retrying uses the same
      // date even if the in-process preference cache already holds it.
    }
    return null;
  }

  final SharedPreferences prefs;
  final String profile;
  int? get starterDay {
    final key = starterKey(profile);
    if (_unconfirmed[prefs]?.containsKey(key) ?? false) return null;
    final stored = prefs.get(key);
    return stored is int && stored >= 0 ? stored : null;
  }
  ProductDetails? product;
  bool busy = false;
  String status = 'Purchases unavailable in this build';
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool closed = false;
  List<int> get credits => [
    ?starterDay,
    for (final key in prefs.getKeys())
      if (key.startsWith('freeze.order.'))
        ..._purchaseCredit(key),
  ];

  List<int> _purchaseCredit(String key) {
    final value = prefs.get(key);
    if (value is! String) return const [];
    final separator = value.lastIndexOf('|');
    if (separator < 0 || value.substring(0, separator) != profile) {
      return const [];
    }
    final day = int.tryParse(value.substring(separator + 1));
    return day == null ? const [] : [day];
  }
  void _update(String message) {
    status = message;
    if (!closed) notifyListeners();
  }
  Future<void> _connect() async {
    try {
      final store = InAppPurchase.instance;
      _sub = store.purchaseStream.listen((list) async {
        for (final item in list.where((i) => i.productID == productId)) {
          if (item.status == PurchaseStatus.pending) { _update('Payment pending'); continue; }
          busy = false;
          if (item.status != PurchaseStatus.purchased && item.status != PurchaseStatus.restored) {
            _update('Purchase canceled or unavailable');
            continue;
          }
          try {
            final id = item.purchaseID;
            if (id == null || id.isEmpty) throw StateError('Missing order');
            final key = 'freeze.order.$id';
            final owner = prefs.getString('freeze.pending') ?? profile;
            if (!prefs.containsKey(key) && !await prefs.setString(key, '$owner|${studyDay(DateTime.now())}')) {
              throw StateError('Cannot save');
            }
            final android = store.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
            final result = await android.consumePurchase(item);
            if (result.responseCode.name != 'ok') throw StateError('Pending consumption');
            await prefs.remove('freeze.pending');
            _update('Freeze saved on this device');
          } catch (_) { _update('Order pending. Reopen the app to retry.'); }
        }
      }, onError: (Object e) { busy = false; _update('Store unavailable'); });
      if (!await store.isAvailable() || closed) return;
      final result = await store.queryProductDetails({productId});
      product = result.productDetails.firstOrNull;
      if (product != null) {
        _update('One freeze for this profile on this device');
        await store.restorePurchases();
      }
    } catch (_) { _update('Store unavailable'); }
  }
  Future<void> buy() async {
    if (busy || product == null) return;
    busy = true;
    _update('Opening Google Play…');
    try {
      if (await prefs.setString('freeze.pending', profile) &&
          await InAppPurchase.instance.buyConsumable(purchaseParam: PurchaseParam(productDetails: product!), autoConsume: false)) {
        return;
      }
    } catch (_) {}
    busy = false;
    _update('Could not open Google Play');
  }
  @override
  void dispose() { closed = true; _sub?.cancel(); super.dispose(); }
}

class StreakScreen extends StatelessWidget {
  const StreakScreen(this.days, this.store, {super.key, this.today});
  final Set<int> days;
  final FreezeStore store;
  final DateTime? today;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (context, child) {
    final now = studyDay(today ?? DateTime.now());
    final s = Streak(days, now, store.credits);
    final next = 30 - s.length % 30;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const blue = Color(0xff119ce5);
    const orange = Color(0xffff9127);
    final surface = dark ? const Color(0xff233643) : Colors.white;
    final edge = dark ? const Color(0xff354c5c) : const Color(0xffdce5eb);
    String date(int day) => MaterialLocalizations.of(context).formatMediumDate(
      DateTime.fromMillisecondsSinceEpoch(day * 86400000, isUtc:true));
    Widget panel(Widget child, {Color? color}) => Container(
      margin: const EdgeInsets.only(bottom: 17),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: color ?? surface, borderRadius: BorderRadius.circular(23),
        border: Border.all(color: color ?? edge,width:2),
        boxShadow: [BoxShadow(color: color == null ? edge : Color.lerp(color, Colors.black,.25)!,
          offset: const Offset(0,5))]),child:child);
    Widget badge(IconData icon, Color color, double size) => Container(
      width:size,height:size,decoration:BoxDecoration(shape:BoxShape.circle,color:color,
        border:Border.all(color:Colors.white,width:3),
        boxShadow:[BoxShadow(color:Color.lerp(color,Colors.black,.28)!,offset:const Offset(0,4))]),
      child:Icon(icon,size:size*.61,color:Colors.white));
    const bold = TextStyle(fontSize:18,fontWeight:FontWeight.w900);
    return Scaffold(appBar: AppBar(title: const Text('Your streak',style:TextStyle(fontWeight:FontWeight.w900))),
      body: SafeArea(child: Center(child: ConstrainedBox(constraints:const BoxConstraints(maxWidth:540),
        child:ListView(padding: const EdgeInsets.fromLTRB(18,10,18,30), children: [
          panel(Column(children:[
            Row(children:[badge(Icons.local_fire_department_rounded,orange,68),
              const SizedBox(width:16),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text('${s.length}-day streak',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:25)),
                Text(days.contains(now) ? 'Today complete' : 'Complete a lesson today'),
              ]))]),
            const SizedBox(height:18),
            Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
              for(var d=now-6;d<=now;d++) Column(children:[
                Text('SMTWTFS'[DateTime.fromMillisecondsSinceEpoch(d*86400000,isUtc:true).weekday%7],
                  style:const TextStyle(fontWeight:FontWeight.w900)),
                const SizedBox(height:6),
                CircleAvatar(radius:16,backgroundColor:days.contains(d)?const Color(0xff53b920):
                    s.frozen.contains(d)?blue:d==now?orange:edge,
                  child:Icon(days.contains(d)?Icons.check_rounded:s.frozen.contains(d)?Icons.ac_unit:
                    d==now?Icons.local_fire_department_rounded:Icons.remove_rounded,size:19,color:Colors.white)),
              ]),
            ]),
          ])),
          panel(Row(children:[badge(Icons.ac_unit,blue,50),const SizedBox(width:14),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('${s.available} ${s.available == 1 ? 'freeze' : 'freezes'} available',
                style:bold.copyWith(color:Colors.white)),
              Text('${store.starterDay != null ? '1 starter · ' : ''}${s.earned} earned · ${s.frozen.length} used',
                style:const TextStyle(color:Colors.white)),
            ]))]),color:const Color(0xff0879b6)),
          panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Next freeze in $next study ${next==1?"day":"days"}',style:bold),
            const SizedBox(height:12),
            LinearProgressIndicator(value:(30-next)/30,color:blue,backgroundColor:edge,
              minHeight:13,borderRadius:BorderRadius.circular(16)),
            for(final n in [next,next+30,next+60])
              Padding(padding:const EdgeInsets.only(top:17),child:Row(children:[
                badge(Icons.ac_unit,n==next?blue:const Color(0xff8299af),40),
                const SizedBox(width:14),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text('Day ${s.length+n}',style:bold),
                  Text(date(now+n-(days.contains(now)?0:1))),
                ])),
                const Text('+1 freeze',style:TextStyle(color:blue,fontWeight:FontWeight.w900)),
              ])),
          ])),
          const Text('Every profile starts with one free freeze. Earn another every 30 study days in a streak. A freeze automatically covers one missed day without increasing your streak.'),
          if (store.starterDay == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Your starter freeze could not be saved. Reopen Abide to retry.'),
            ),
          if (store.product != null) ...[
            const SizedBox(height:14),
            FilledButton.icon(onPressed:store.busy?null:store.buy,icon:const Icon(Icons.ac_unit),
              label:Text('Buy 1 freeze · ${store.product!.price}')),
            Text(store.status,textAlign:TextAlign.center),
          ],
          for(final d in s.frozen.reversed.take(10))
            ListTile(leading:const Icon(Icons.ac_unit),title:const Text('Streak protected'),subtitle:Text(date(d))),
        ])))));
  });
}
