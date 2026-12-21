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
  FreezeStore(this.prefs, this.profile) {
    if (billingEnabled) _connect();
  }
  final SharedPreferences prefs;
  final String profile;
  ProductDetails? product;
  bool busy = false;
  String status = 'Purchases unavailable in this build';
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool closed = false;
  List<int> get credits => [
    for (final key in prefs.getKeys())
      if (key.startsWith('freeze.order.') && prefs.getString(key)?.split('|').first == profile)
        int.parse(prefs.getString(key)!.split('|').last)
  ];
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
  const StreakScreen(this.days, this.store, {super.key});
  final Set<int> days;
  final FreezeStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (context, child) {
    final now = studyDay(DateTime.now());
    final s = Streak(days, now, store.credits);
    final next = 30 - s.length % 30;
    final theme = Theme.of(context);
    return Scaffold(appBar: AppBar(title: const Text('Your streak')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Icon(Icons.local_fire_department_rounded, size: 72, color: Colors.orange),
        Text('${s.length}-day streak', textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 20),
        Card(child: ListTile(leading: const Icon(Icons.ac_unit, color: Colors.lightBlue),
          title: Text('${s.available} freezes available'), subtitle: Text('${s.earned} earned · ${s.frozen.length} used'))),
        const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text(
          'A freeze automatically protects one missed day. It keeps your streak alive without adding a study day. Earn one every 30 days of streak growth.')),
        LinearProgressIndicator(value: (30-next)/30, minHeight: 8, borderRadius: BorderRadius.circular(8)),
        const SizedBox(height: 12),
        Text('Next freeze in $next study ${next == 1 ? "day" : "days"}', style: theme.textTheme.titleMedium),
        for (final n in [next, next+30, next+60])
          ListTile(leading: Icon(n == next ? Icons.ac_unit : Icons.circle_outlined),
            title: Text('Day ${s.length+n}'), trailing: const Text('+1 freeze'),
            subtitle: Text('On track for ${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch((now+n-(days.contains(now) ? 0 : 1))*86400000,isUtc:true))}')),
        FilledButton.icon(onPressed: store.product == null || store.busy ? null : store.buy,
          icon: const Icon(Icons.ac_unit), label: Text('Buy 1 freeze · ${store.product?.price ?? r"$1.99"}')),
        Text(store.status, textAlign: TextAlign.center),
        for (final d in s.frozen.reversed.take(10))
          ListTile(leading: const Icon(Icons.ac_unit), title: const Text('Streak protected'),
            subtitle: Text(MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(d*86400000,isUtc:true)))),
      ]));
  });
}
