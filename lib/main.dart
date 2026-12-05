import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const owner = 'احمد عصام محمد توفيق حسن';
const kStore = 'rayy_v1';
const kLang = 'rayy_lang';

String dkey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Day {
  int glasses;
  double sleep;
  Day({this.glasses = 0, this.sleep = 0});
  Map<String, dynamic> toJson() => {'g': glasses, 's': sleep};
  static Day fromJson(Map<String, dynamic> m) =>
      Day(glasses: (m['g'] as num?)?.toInt() ?? 0, sleep: (m['s'] as num?)?.toDouble() ?? 0);
}

class L {
  final bool ar;
  L(this.ar);
  String t(String a, String e) => ar ? a : e;
}

void main() => runApp(const App());

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => AppState();
}

class AppState extends State<App> {
  bool ar = true;
  bool ready = false;
  Map<String, Day> days = {};
  int goal = 8;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    ar = sp.getBool(kLang) ?? true;
    goal = sp.getInt('${kStore}_goal') ?? 8;
    final raw = sp.getString(kStore);
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        days = m.map((k, v) => MapEntry(k, Day.fromJson(Map<String, dynamic>.from(v))));
      } catch (_) {}
    }
    setState(() => ready = true);
  }

  Future<void> _save() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(kStore, jsonEncode(days.map((k, v) => MapEntry(k, v.toJson()))));
    await sp.setInt('${kStore}_goal', goal);
  }

  Day today() => days[dkey(DateTime.now())] ??= Day();

  void addGlass() {
    setState(() => today().glasses++);
    _save();
  }

  void undoGlass() {
    final t = today();
    if (t.glasses == 0) return;
    setState(() => t.glasses--);
    _save();
  }

  void setSleep(double h) {
    setState(() => today().sleep = h);
    _save();
  }

  void setGoal(int g) {
    setState(() => goal = g);
    _save();
  }

  Future<void> setLang(bool v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(kLang, v);
    setState(() => ar = v);
  }

  @override
  Widget build(BuildContext context) {
    final l = L(ar);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RAYY',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF35B6FF), brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF0B0D12),
      ),
      builder: (c, child) => Directionality(textDirection: ar ? TextDirection.rtl : TextDirection.ltr, child: child!),
      home: ready ? Home(state: this, l: l) : const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

class Home extends StatelessWidget {
  final AppState state;
  final L l;
  Home({super.key, required this.state, required this.l});

  @override
  Widget build(BuildContext context) {
    final t = state.today();
    final pct = (t.glasses / state.goal).clamp(0.0, 1.0);
    final now = DateTime.now();
    final week = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    final avgSleep = (() {
      final vals = week.map((d) => state.days[dkey(d)]?.sleep ?? 0).where((v) => v > 0).toList();
      if (vals.isEmpty) return 0.0;
      return vals.reduce((a, b) => a + b) / vals.length;
    })();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0D12),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('RAYY · ريّ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(owner, style: const TextStyle(fontSize: 11, color: Colors.white54)),
        ]),
        actions: [
          TextButton(onPressed: () => state.setLang(!state.ar), child: Text(state.ar ? 'EN' : 'ع', style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1173C4), Color(0xFF35B6FF)]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(children: [
              Text(l.t('مياه اليوم', 'Water today'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 12),
              SizedBox(
                width: 132,
                height: 132,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: CircularProgressIndicator(
                      value: pct,
                      strokeWidth: 12,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${t.glasses}', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('/ ${state.goal}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ]),
                ]),
              ),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton.filledTonal(onPressed: state.undoGlass, icon: const Icon(Icons.remove)),
                const SizedBox(width: 18),
                FilledButton.icon(
                  onPressed: state.addGlass,
                  icon: const Icon(Icons.water_drop, size: 18),
                  label: Text(l.t('كوب مياه', 'Glass of water')),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF12151D), borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.bedtime, size: 18, color: Color(0xFFB98CFF)),
                const SizedBox(width: 8),
                Text(l.t('نوم الليلة الماضية', 'Last night sleep'), style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: Slider(
                    value: t.sleep,
                    max: 12,
                    divisions: 24,
                    label: '${t.sleep.toStringAsFixed(1)} ${l.t("ساعة", "h")}',
                    onChanged: (v) => state.setSleep(v),
                  ),
                ),
                Text('${t.sleep.toStringAsFixed(1)} ${l.t("س", "h")}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
              Text('${l.t("متوسط الأسبوع", "Weekly average")}: ${avgSleep.toStringAsFixed(1)} ${l.t("ساعة", "h")}',
                  style: const TextStyle(fontSize: 12, color: Colors.white54)),
            ]),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF12151D), borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('آخر 7 أيام', 'Last 7 days'), style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: week.map((d) {
                  final day = state.days[dkey(d)];
                  final g = day?.glasses ?? 0;
                  final s = day?.sleep ?? 0;
                  final h = (g / state.goal).clamp(0.0, 1.0);
                  return Column(children: [
                    Container(
                      width: 26,
                      height: 70,
                      alignment: Alignment.bottomCenter,
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
                      child: Container(
                        width: 26,
                        height: 70 * h,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xFF1173C4), Color(0xFF35B6FF)]),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${d.day}', style: const TextStyle(fontSize: 9, color: Colors.white38)),
                    Text(s > 0 ? '${s.toStringAsFixed(0)}h' : '-', style: const TextStyle(fontSize: 9, color: Color(0xFFB98CFF))),
                  ]);
                }).toList(),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF12151D), borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              Text(l.t('هدفي في اليوم', 'Daily goal'), style: const TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(onPressed: state.goal > 1 ? () => state.setGoal(state.goal - 1) : null, icon: const Icon(Icons.remove_circle_outline)),
              Text('${state.goal} ${l.t("كوب", "glasses")}', style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(onPressed: state.goal < 20 ? () => state.setGoal(state.goal + 1) : null, icon: const Icon(Icons.add_circle_outline)),
            ]),
          ),
          const SizedBox(height: 12),
          Text(l.t('كل حاجة بتتسجل على جهازك فقط، بدون إنترنت وبدون حساب.', 'Everything stays on your device. No internet, no account.'),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.white38)),
        ],
      ),
    );
  }
}
