import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kBannerAdId = String.fromEnvironment(
  'ADMOB_BANNER_ID',
  defaultValue: 'ca-app-pub-3940256099942544/6300978111',
);
const String kInterstitialAdId = String.fromEnvironment(
  'ADMOB_INTERSTITIAL_ID',
  defaultValue: 'ca-app-pub-3940256099942544/1033173712',
);
const String kRewardedAdId = String.fromEnvironment(
  'ADMOB_REWARDED_ID',
  defaultValue: 'ca-app-pub-3940256099942544/5224354917',
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    await MobileAds.instance.initialize();
  }
  runApp(const EmiRescueIndiaApp());
}

class EmiRescueIndiaApp extends StatelessWidget {
  const EmiRescueIndiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EMI Rescue India',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F6F9),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B1F2A),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const MainShell(),
    );
  }
}

class LoanCategoryMeta {
  final String key;
  final String label;
  final Color color;
  final double typicalApr;
  final bool toxic;
  final IconData icon;

  const LoanCategoryMeta({
    required this.key,
    required this.label,
    required this.color,
    required this.typicalApr,
    required this.toxic,
    required this.icon,
  });
}

const Map<String, LoanCategoryMeta> kLoanCategories = {
  'payday': LoanCategoryMeta(
    key: 'payday',
    label: 'Payday / Instant App Loan',
    color: Color(0xFFDC2626),
    typicalApr: 120.0,
    toxic: true,
    icon: Icons.bolt,
  ),
  'credit_card': LoanCategoryMeta(
    key: 'credit_card',
    label: 'Credit Card / Revolving EMI',
    color: Color(0xFFE11D48),
    typicalApr: 39.6,
    toxic: true,
    icon: Icons.credit_card,
  ),
  'bnpl': LoanCategoryMeta(
    key: 'bnpl',
    label: 'BNPL (Buy Now Pay Later)',
    color: Color(0xFFEA580C),
    typicalApr: 28.0,
    toxic: true,
    icon: Icons.shopping_bag,
  ),
  'personal': LoanCategoryMeta(
    key: 'personal',
    label: 'Personal Loan (Bank / NBFC)',
    color: Color(0xFFD97706),
    typicalApr: 15.5,
    toxic: false,
    icon: Icons.person,
  ),
  'home': LoanCategoryMeta(
    key: 'home',
    label: 'Home Loan / LAP',
    color: Color(0xFF0F766E),
    typicalApr: 8.85,
    toxic: false,
    icon: Icons.home,
  ),
  'vehicle': LoanCategoryMeta(
    key: 'vehicle',
    label: 'Car / Two-Wheeler Loan',
    color: Color(0xFF2563EB),
    typicalApr: 11.2,
    toxic: false,
    icon: Icons.directions_car,
  ),
  'gold': LoanCategoryMeta(
    key: 'gold',
    label: 'Gold Loan',
    color: Color(0xFFCA8A04),
    typicalApr: 11.5,
    toxic: false,
    icon: Icons.workspace_premium,
  ),
  'consumer': LoanCategoryMeta(
    key: 'consumer',
    label: 'Mobile / Consumer EMI',
    color: Color(0xFF4F46E5),
    typicalApr: 18.0,
    toxic: false,
    icon: Icons.smartphone,
  ),
  'education': LoanCategoryMeta(
    key: 'education',
    label: 'Education Loan',
    color: Color(0xFF0891B2),
    typicalApr: 10.5,
    toxic: false,
    icon: Icons.school,
  ),
  'business': LoanCategoryMeta(
    key: 'business',
    label: 'Business / MSME / Mudra',
    color: Color(0xFF059669),
    typicalApr: 13.5,
    toxic: false,
    icon: Icons.storefront,
  ),
  'local': LoanCategoryMeta(
    key: 'local',
    label: 'Microfinance / Local Loan',
    color: Color(0xFF7C3AED),
    typicalApr: 24.0,
    toxic: false,
    icon: Icons.groups,
  ),
};

class LoanItem {
  final String id;
  final String category;
  final String lender;
  final double balance;
  final double apr;
  final double emi;
  final int dueDay;
  final bool paidThisMonth;

  const LoanItem({
    required this.id,
    required this.category,
    required this.lender,
    required this.balance,
    required this.apr,
    required this.emi,
    required this.dueDay,
    this.paidThisMonth = false,
  });

  LoanItem copyWith({
    String? category,
    String? lender,
    double? balance,
    double? apr,
    double? emi,
    int? dueDay,
    bool? paidThisMonth,
  }) {
    return LoanItem(
      id: id,
      category: category ?? this.category,
      lender: lender ?? this.lender,
      balance: balance ?? this.balance,
      apr: apr ?? this.apr,
      emi: emi ?? this.emi,
      dueDay: dueDay ?? this.dueDay,
      paidThisMonth: paidThisMonth ?? this.paidThisMonth,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'lender': lender,
        'balance': balance,
        'apr': apr,
        'emi': emi,
        'dueDay': dueDay,
        'paidThisMonth': paidThisMonth,
      };

  factory LoanItem.fromJson(Map<String, dynamic> j) => LoanItem(
        id: j['id'] as String,
        category: (j['category'] as String?) ?? 'personal',
        lender: (j['lender'] as String?) ?? 'Loan',
        balance: (j['balance'] as num).toDouble(),
        apr: (j['apr'] as num).toDouble(),
        emi: (j['emi'] as num).toDouble(),
        dueDay: (j['dueDay'] as num).toInt().clamp(1, 28),
        paidThisMonth: (j['paidThisMonth'] as bool?) ?? false,
      );
}

class PayoffMilestone {
  final int month;
  final String lender;
  final double freedEmi;
  const PayoffMilestone(this.month, this.lender, this.freedEmi);
}

class SimResult {
  final int months;
  final double totalInterest;
  final bool stuck;
  final List<double> series;
  final List<PayoffMilestone> milestones;

  const SimResult({
    required this.months,
    required this.totalInterest,
    required this.stuck,
    required this.series,
    required this.milestones,
  });
}

String fmtINR(double val) {
  final rounded = val.round();
  final neg = rounded < 0 ? '-' : '';
  final s = rounded.abs().toString();
  if (s.length <= 3) return '$neg₹$s';
  final last3 = s.substring(s.length - 3);
  final rest = s.substring(0, s.length - 3);
  final formattedRest = rest.replaceAllMapped(
    RegExp(r'(\d)(?=(\d\d)+$)'),
    (m) => '${m[1]},',
  );
  return '$neg₹$formattedRest,$last3';
}

String fmtMonths(int totalMonths) {
  if (totalMonths <= 0) return '0 mo';
  final y = totalMonths ~/ 12;
  final m = totalMonths % 12;
  if (y == 0) return '$m mo';
  if (m == 0) return '$y yr';
  return '$y yr $m mo';
}

String getMonogram(String text) {
  final parts = text.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase();
  if (parts.isNotEmpty) {
    return parts[0].substring(0, min(2, parts[0].length)).toUpperCase();
  }
  return 'LN';
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  double _monthlyIncome = 48000;
  double _extraMonthly = 3000;
  double _lumpSum = 0;
  bool _avalanche = true;
  bool _rollover = true;
  bool _detailedTableUnlocked = false;

  double _bounceFee = 590;
  int _missedCount = 2;

  List<LoanItem> _loans = [];
  final TextEditingController _incomeCtrl = TextEditingController();

  BannerAd? _bannerAd;
  bool _bannerReady = false;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  DateTime? _lastInterstitialAt;

  @override
  void initState() {
    super.initState();
    _loadData();
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      _loadBanner();
      _loadInterstitial();
      _loadRewarded();
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    _incomeCtrl.dispose();
    super.dispose();
  }

  void _loadBanner() {
    _bannerAd = BannerAd(
      adUnitId: kBannerAdId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _bannerReady = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
        },
      ),
    )..load();
  }

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: kInterstitialAdId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  void _showInterstitialThrottled() {
    if (_interstitialAd == null) return;
    final now = DateTime.now();
    if (_lastInterstitialAt != null && now.difference(_lastInterstitialAt!).inSeconds < 90) {
      return;
    }
    _lastInterstitialAt = now;
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _interstitialAd = null;
        _loadInterstitial();
      },
    );
    _interstitialAd!.show();
  }

  void _loadRewarded() {
    RewardedAd.load(
      adUnitId: kRewardedAdId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (_) => _rewardedAd = null,
      ),
    );
  }

  void _unlockWithRewardedAd() {
    if (_rewardedAd == null) {
      setState(() => _detailedTableUnlocked = true);
      _loadRewarded();
      return;
    }
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _rewardedAd = null;
        setState(() => _detailedTableUnlocked = true);
        _loadRewarded();
      },
    );
    _rewardedAd!.show(
      onUserEarnedReward: (_, __) {
        if (mounted) setState(() => _detailedTableUnlocked = true);
      },
    );
  }

  List<LoanItem> _defaultSampleLoans() => const [
        LoanItem(
          id: 's1',
          category: 'payday',
          lender: 'QuickCash Instant App',
          balance: 18000,
          apr: 144.0,
          emi: 4500,
          dueDay: 4,
        ),
        LoanItem(
          id: 's2',
          category: 'credit_card',
          lender: 'Bank Credit Card EMI',
          balance: 62000,
          apr: 39.6,
          emi: 4200,
          dueDay: 10,
        ),
        LoanItem(
          id: 's3',
          category: 'personal',
          lender: 'NBFC Personal Loan',
          balance: 185000,
          apr: 16.5,
          emi: 7200,
          dueDay: 15,
          paidThisMonth: true,
        ),
        LoanItem(
          id: 's4',
          category: 'vehicle',
          lender: 'Two-Wheeler Finance',
          balance: 54000,
          apr: 11.8,
          emi: 3100,
          dueDay: 22,
        ),
      ];

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIncome = prefs.getDouble('monthly_income') ?? 48000;
    final rawLoans = prefs.getString('loans_v2');
    List<LoanItem> loaded;
    if (rawLoans != null) {
      final list = jsonDecode(rawLoans) as List<dynamic>;
      loaded = list.map((e) => LoanItem.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      loaded = _defaultSampleLoans();
    }
    if (mounted) {
      setState(() {
        _monthlyIncome = savedIncome;
        _incomeCtrl.text = savedIncome.toStringAsFixed(0);
        _loans = loaded;
      });
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('monthly_income', _monthlyIncome);
    await prefs.setString('loans_v2', jsonEncode(_loans.map((e) => e.toJson()).toList()));
  }

  SimResult _simulate({
    required double extraMonthly,
    required double lumpSum,
    required bool avalanche,
    required bool rollover,
  }) {
    if (_loans.isEmpty) {
      return const SimResult(months: 0, totalInterest: 0, stuck: false, series: [0], milestones: []);
    }

    final bals = _loans.map((l) => max(0.0, l.balance)).toList();
    final rates = _loans.map((l) => max(0.0, l.apr) / 1200.0).toList();
    final emis = _loans.map((l) => max(0.0, l.emi)).toList();
    final names = _loans.map((l) => l.lender).toList();
    final closed = List<int?>.filled(_loans.length, null);
    final milestones = <PayoffMilestone>[];

    final series = <double>[bals.fold(0.0, (a, b) => a + b)];

    double lumpPool = max(0.0, lumpSum);
    while (lumpPool > 0.5 && bals.any((b) => b > 0.5)) {
      final idxList = <int>[];
      for (int i = 0; i < bals.length; i++) {
        if (bals[i] > 0.5) idxList.add(i);
      }
      idxList.sort((a, b) => avalanche ? rates[b].compareTo(rates[a]) : bals[a].compareTo(bals[b]));
      final t = idxList.first;
      final pay = min(lumpPool, bals[t]);
      bals[t] -= pay;
      lumpPool -= pay;
      if (bals[t] <= 0.5 && closed[t] == null) {
        bals[t] = 0;
        closed[t] = 1;
        milestones.add(PayoffMilestone(1, names[t], emis[t]));
      }
    }

    int months = 0;
    double totalInterest = 0;

    while (months < 600 && bals.any((b) => b > 0.5)) {
      months++;
      double extraPool = max(0.0, extraMonthly);

      for (int i = 0; i < bals.length; i++) {
        if (bals[i] <= 0.5) {
          if (rollover) extraPool += emis[i];
          continue;
        }
        final interest = bals[i] * rates[i];
        totalInterest += interest;
        bals[i] += interest;
        final pay = min(emis[i], bals[i]);
        bals[i] -= pay;
        if (rollover && pay < emis[i]) {
          extraPool += (emis[i] - pay);
        }
        if (bals[i] <= 0.5 && closed[i] == null) {
          bals[i] = 0;
          closed[i] = months;
          milestones.add(PayoffMilestone(months, names[i], emis[i]));
        }
      }

      while (extraPool > 0.5 && bals.any((b) => b > 0.5)) {
        final idxList = <int>[];
        for (int i = 0; i < bals.length; i++) {
          if (bals[i] > 0.5) idxList.add(i);
        }
        idxList.sort((a, b) => avalanche ? rates[b].compareTo(rates[a]) : bals[a].compareTo(bals[b]));
        final t = idxList.first;
        final pay = min(extraPool, bals[t]);
        bals[t] -= pay;
        extraPool -= pay;
        if (bals[t] <= 0.5 && closed[t] == null) {
          bals[t] = 0;
          closed[t] = months;
          milestones.add(PayoffMilestone(months, names[t], emis[t]));
        }
      }

      series.add(bals.fold(0.0, (a, b) => a + b));
    }

    return SimResult(
      months: months,
      totalInterest: totalInterest,
      stuck: bals.any((b) => b > 0.5),
      series: series,
      milestones: milestones,
    );
  }

  void _openLoanSheet([LoanItem? existing]) {
    String selectedCat = existing?.category ?? 'payday';
    final lenderCtrl = TextEditingController(text: existing?.lender ?? '');
    final balCtrl = TextEditingController(text: existing != null ? existing.balance.toStringAsFixed(0) : '');
    final aprCtrl = TextEditingController(
      text: existing != null ? existing.apr.toString() : kLoanCategories[selectedCat]!.typicalApr.toString(),
    );
    final emiCtrl = TextEditingController(text: existing != null ? existing.emi.toStringAsFixed(0) : '');
    final dayCtrl = TextEditingController(text: (existing?.dueDay ?? 5).toString());
    final monthsHelperCtrl = TextEditingController(text: '24');
    final paydayFeeCtrl = TextEditingController();
    int paydayCycleDays = 15;
    String paydayNote = 'Enter balance + cycle fee to reveal hidden Annual APR.';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void recalcPayday() {
            final b = double.tryParse(balCtrl.text) ?? 0;
            final f = double.tryParse(paydayFeeCtrl.text) ?? 0;
            if (b > 0 && f > 0) {
              final trueApr = (f / b) * (365.0 / paydayCycleDays) * 100.0;
              aprCtrl.text = trueApr.toStringAsFixed(1);
              if (emiCtrl.text.isEmpty) {
                emiCtrl.text = max(f * (30.0 / paydayCycleDays), (b + f) * (15.0 / paydayCycleDays)).round().toString();
              }
              setModalState(() {
                paydayNote = 'Hidden True Annual APR = ${trueApr.toStringAsFixed(0)}% / year!';
              });
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        existing == null ? 'Add Active Loan / EMI' : 'Edit Loan',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  DropdownButtonFormField<String>(
                    value: selectedCat,
                    decoration: const InputDecoration(
                      labelText: 'Loan Category (All 11 Indian Types)',
                      border: OutlineInputBorder(),
                    ),
                    items: kLoanCategories.values
                        .map((c) => DropdownMenuItem(
                              value: c.key,
                              child: Row(
                                children: [
                                  Icon(c.icon, size: 18, color: c.color),
                                  const SizedBox(width: 8),
                                  Text(c.label),
                                ],
                              ),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setModalState(() {
                        selectedCat = v;
                        if (existing == null) {
                          aprCtrl.text = kLoanCategories[v]!.typicalApr.toString();
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: lenderCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Lender / Bank / App Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (selectedCat == 'payday') ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Payday / Instant App True APR Revealer',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFC2410C), fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<int>(
                                  value: paydayCycleDays,
                                  decoration: const InputDecoration(
                                    labelText: 'Cycle',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 7, child: Text('7 Days')),
                                    DropdownMenuItem(value: 15, child: Text('15 Days')),
                                    DropdownMenuItem(value: 30, child: Text('30 Days')),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setModalState(() => paydayCycleDays = v);
                                      recalcPayday();
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: paydayFeeCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Fee / Cycle (₹)',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (_) => recalcPayday(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            paydayNote,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF9A3412)),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: balCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Balance (₹)',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) {
                            if (selectedCat == 'payday') recalcPayday();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: aprCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'APR (% / yr)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF99F6E4)),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Auto-calc EMI from months left:', style: TextStyle(fontSize: 12)),
                        ),
                        SizedBox(
                          width: 56,
                          child: TextField(
                            controller: monthsHelperCtrl,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 6),
                        FilledButton(
                          onPressed: () {
                            final p = double.tryParse(balCtrl.text) ?? 0;
                            final a = double.tryParse(aprCtrl.text) ?? 0;
                            final n = max(1, int.tryParse(monthsHelperCtrl.text) ?? 12);
                            if (p <= 0) return;
                            final r = a / 1200.0;
                            final emi = r == 0 ? p / n : (p * r * pow(1 + r, n)) / (pow(1 + r, n) - 1);
                            emiCtrl.text = emi.round().toString();
                          },
                          child: const Text('Calc'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: emiCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Monthly EMI (₹)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: dayCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Due Day (1-28)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                    onPressed: () {
                      final bal = double.tryParse(balCtrl.text) ?? 0;
                      final apr = double.tryParse(aprCtrl.text) ?? 0;
                      final emi = double.tryParse(emiCtrl.text) ?? 0;
                      final day = (int.tryParse(dayCtrl.text) ?? 5).clamp(1, 28);
                      if (bal <= 0 || emi <= 0) return;
                      final name = lenderCtrl.text.trim().isEmpty
                          ? kLoanCategories[selectedCat]!.label
                          : lenderCtrl.text.trim();

                      setState(() {
                        if (existing != null) {
                          final idx = _loans.indexWhere((x) => x.id == existing.id);
                          if (idx != -1) {
                            _loans[idx] = existing.copyWith(
                              category: selectedCat,
                              lender: name,
                              balance: bal,
                              apr: apr,
                              emi: emi,
                              dueDay: day,
                            );
                          }
                        } else {
                          _loans.insert(
                            0,
                            LoanItem(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              category: selectedCat,
                              lender: name,
                              balance: bal,
                              apr: apr,
                              emi: emi,
                              dueDay: day,
                            ),
                          );
                        }
                      });
                      _saveData();
                      Navigator.pop(ctx);
                      _showInterstitialThrottled();
                    },
                    child: const Text('Save Loan Offline', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDashboardTab() {
    final totalEmi = _loans.fold<double>(0, (s, l) => s + l.emi);
    final totalDebt = _loans.fold<double>(0, (s, l) => s + l.balance);
    final cashLeft = _monthlyIncome - totalEmi;
    final ratio = _monthlyIncome > 0 ? (totalEmi / _monthlyIncome) * 100.0 : (totalEmi > 0 ? 100.0 : 0.0);
    final annualInt = _loans.fold<double>(0, (s, l) => s + (l.balance * l.apr / 100.0));
    final dailyBurn = annualInt / 365.0;
    final monthlyBurn = annualInt / 12.0;
    final weightedApr = totalDebt > 0 ? (annualInt / totalDebt) * 100.0 : 0.0;

    Color statusColor = const Color(0xFF15803D);
    String statusText = 'SAFE ZONE';
    if (ratio > 50) {
      statusColor = const Color(0xFFDC2626);
      statusText = 'DANGER ZONE — DEFAULT RISK';
    } else if (ratio > 35) {
      statusColor = const Color(0xFFD97706);
      statusText = 'STRESSED — STOP NEW EMIs';
    }

    double toxicAmt = 0, midAmt = 0, stdAmt = 0;
    for (final l in _loans) {
      final cat = kLoanCategories[l.category] ?? kLoanCategories['personal']!;
      if (cat.toxic || l.apr >= 24) {
        toxicAmt += l.balance;
      } else if (l.apr >= 13) {
        midAmt += l.balance;
      } else {
        stdAmt += l.balance;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: weightedApr < 14 && totalDebt > 0
                  ? [const Color(0xFF065F46), const Color(0xFF0F766E)]
                  : [const Color(0xFF7F1D1D), const Color(0xFFB91C1C)],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('DAILY INTEREST DRAIN',
                      style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text('${fmtINR(dailyBurn)} / day',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  Text('${fmtINR(monthlyBurn)} lost in interest / month',
                      style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Weighted APR', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  Text('${weightedApr.toStringAsFixed(1)}%',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextField(
                  controller: _incomeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Monthly Take-Home Income (₹)',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    final parsed = double.tryParse(v);
                    if (parsed != null && parsed >= 0) {
                      setState(() => _monthlyIncome = parsed);
                      _saveData();
                    }
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 220,
                  height: 125,
                  child: CustomPaint(
                    painter: _StressGaugePainter(ratio: ratio.clamp(0, 100), color: statusColor),
                    child: Align(
                      alignment: const Alignment(0, 0.72),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${ratio.toStringAsFixed(1)}%',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                          const Text('INCOME TO EMIs',
                              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.black54)),
                        ],
                      ),
                    ),
                  ),
                ),
                Chip(
                  label: Text(statusText, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  backgroundColor: statusColor,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _kpiTile('Total EMIs', fmtINR(totalEmi), Colors.black87)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _kpiTile(
                        'Cash Left',
                        fmtINR(cashLeft),
                        cashLeft < 5000 ? const Color(0xFFDC2626) : const Color(0xFF15803D),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _kpiTile('Total Debt', fmtINR(totalDebt), Colors.black87)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Toxic vs. Standard Debt Mix (${_loans.length} loans)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CustomPaint(
                        painter: _DonutPainter(toxic: toxicAmt, mid: midAmt, std: stdAmt),
                        child: Center(
                          child: Text(
                            '${totalDebt > 0 ? ((toxicAmt / totalDebt) * 100).round() : 0}%\nTOXIC',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        children: [
                          _legendRow('Payday / Card / 24%+', toxicAmt, totalDebt, const Color(0xFFDC2626)),
                          _legendRow('Medium (13%–24%)', midAmt, totalDebt, const Color(0xFFF59E0B)),
                          _legendRow('Standard (<13%)', stdAmt, totalDebt, const Color(0xFF0F766E)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _kpiTile(String lbl, String val, Color col) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Text(lbl, style: const TextStyle(fontSize: 10.5, color: Colors.black54, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(val, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: col)),
          ],
        ),
      );

  Widget _legendRow(String label, double amt, double total, Color color) {
    final pct = total > 0 ? ((amt / total) * 100).round() : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
          Text('$pct%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildLoansTab() {
    if (_loans.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.account_balance_wallet_outlined, size: 54, color: Colors.teal),
              SizedBox(height: 10),
              Text('No Active Loans Tracked', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('Tap "+ Add Loan" to track Bank, NBFC, Credit Card, BNPL or Payday loans.',
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
      itemCount: _loans.length,
      itemBuilder: (ctx, i) {
        final l = _loans[i];
        final cat = kLoanCategories[l.category] ?? kLoanCategories['personal']!;
        final isToxic = cat.toxic || l.apr >= 24;
        final monthlyInt = l.balance * (l.apr / 1200.0);
        final negAmort = l.emi <= monthlyInt && l.balance > 0;

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(color: isToxic ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(color: cat.color, borderRadius: BorderRadius.circular(12)),
                          child: Icon(cat.icon, color: Colors.white, size: 22),
                        ),
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: Text(getMonogram(l.lender),
                                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.lender, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                          Text(cat.label, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(fmtINR(l.emi), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const Text('/ month', style: TextStyle(fontSize: 10.5, color: Colors.black54)),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Bal: ${fmtINR(l.balance)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    Text('APR: ${l.apr}%',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isToxic ? const Color(0xFFDC2626) : Colors.black87)),
                    Text('Due: ${l.dueDay}th', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
                if (negAmort)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Warning: Monthly interest (${fmtINR(monthlyInt)}) exceeds EMI! Debt is growing.',
                      style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      icon: Icon(l.paidThisMonth ? Icons.check_circle : Icons.radio_button_unchecked, size: 16),
                      label: Text(l.paidThisMonth ? 'Paid' : 'Mark Paid', style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        setState(() => _loans[i] = l.copyWith(paidThisMonth: !l.paidThisMonth));
                        _saveData();
                      },
                    ),
                    const SizedBox(width: 6),
                    TextButton(onPressed: () => _openLoanSheet(l), child: const Text('Edit')),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () {
                        setState(() => _loans.removeAt(i));
                        _saveData();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEscapeTab() {
    final base = _simulate(extraMonthly: 0, lumpSum: 0, avalanche: true, rollover: false);
    final plan = _simulate(
      extraMonthly: _extraMonthly,
      lumpSum: _lumpSum,
      avalanche: _avalanche,
      rollover: _rollover,
    );
    final monthsSaved = max(0, base.months - plan.months);
    final intSaved = max(0.0, base.totalInterest - plan.totalInterest);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Debt Freedom Strategy', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Avalanche (Save ₹)')),
                    ButtonSegment(value: false, label: Text('Snowball (Fast Wins)')),
                  ],
                  selected: {_avalanche},
                  onSelectionChanged: (s) => setState(() => _avalanche = s.first),
                ),
                const SizedBox(height: 12),
                Text('Extra Monthly Payment: ${fmtINR(_extraMonthly)} / mo',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(
                  value: _extraMonthly,
                  min: 0,
                  max: 30000,
                  divisions: 60,
                  onChanged: (v) => setState(() => _extraMonthly = v),
                ),
                Text('Month-1 Lump Sum Prepayment: ${fmtINR(_lumpSum)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(
                  value: _lumpSum,
                  min: 0,
                  max: 100000,
                  divisions: 50,
                  onChanged: (v) => setState(() => _lumpSum = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rollover closed EMIs to next loan', style: TextStyle(fontSize: 13)),
                  value: _rollover,
                  onChanged: (v) => setState(() => _rollover = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          color: const Color(0xFFF0FDFA),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF99F6E4)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your Debt-Free Blueprint',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF115E59))),
                const SizedBox(height: 10),
                if (plan.stuck)
                  const Text(
                    'Warning: One or more EMIs do not cover monthly interest. Increase payment!',
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                _statRow('Normal Payoff Time', base.stuck ? '50+ yrs' : fmtMonths(base.months)),
                _statRow('Rescue Plan Time', plan.stuck ? '50+ yrs' : fmtMonths(plan.months)),
                _statRow('Time Saved', '${fmtMonths(monthsSaved)} faster', highlight: true),
                const Divider(),
                _statRow('Normal Interest Cost', fmtINR(base.totalInterest)),
                _statRow('Rescue Plan Interest', fmtINR(plan.totalInterest)),
                _statRow('Total Interest Saved', fmtINR(intSaved), highlight: true),
                const SizedBox(height: 12),
                Container(
                  height: 145,
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: CustomPaint(
                    painter: _PayoffLinePainter(baseSeries: base.series, planSeries: plan.series),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Step-by-Step Closure Order', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 8),
                if (!_detailedTableUnlocked)
                  FilledButton.icon(
                    onPressed: _unlockWithRewardedAd,
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('Watch Short Ad to Unlock Full Closure Timeline'),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                  )
                else if (plan.milestones.isEmpty)
                  const Text('Add loans to see payoff milestones.')
                else
                  ...plan.milestones.asMap().entries.map(
                        (e) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 14,
                            backgroundColor: const Color(0xFF0F766E),
                            child: Text('${e.key + 1}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                          title: Text(e.value.lender, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Frees ${fmtINR(e.value.freedEmi)}/mo cash flow'),
                          trailing: Chip(label: Text('Month ${e.value.month}')),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statRow(String label, String val, {bool highlight = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text(
              val,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: highlight ? 15.5 : 13.5,
                color: highlight ? const Color(0xFF0F766E) : Colors.black87,
              ),
            ),
          ],
        ),
      );

  Widget _buildRiskTab() {
    final today = DateTime.now().day;
    double next7 = 0, unpaid = 0;
    final sorted = [..._loans]..sort((a, b) => a.dueDay.compareTo(b.dueDay));
    for (final l in sorted) {
      if (!l.paidThisMonth) {
        unpaid += l.emi;
        int diff = l.dueDay - today;
        if (diff < 0) diff += 30;
        if (diff <= 7) next7 += l.emi;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E293B)]),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cash Needed Next 7 Days', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  Text(fmtINR(next7),
                      style: const TextStyle(color: Color(0xFF5EEAD4), fontSize: 24, fontWeight: FontWeight.w800)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Unpaid This Month', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                  Text(fmtINR(unpaid),
                      style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 16, fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ECS / NACH Bounce Penalty Estimator',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 8),
                Text('Bounce Fee per EMI: ${fmtINR(_bounceFee)}'),
                Slider(
                  value: _bounceFee,
                  min: 250,
                  max: 1500,
                  divisions: 25,
                  onChanged: (v) => setState(() => _bounceFee = v),
                ),
                Text('Missed EMIs: $_missedCount'),
                Slider(
                  value: _missedCount.toDouble(),
                  min: 1,
                  max: 12,
                  divisions: 11,
                  onChanged: (v) => setState(() => _missedCount = v.round()),
                ),
                Text(
                  'Direct Penalty Waste: ${fmtINR(_bounceFee * _missedCount)} (excl. penal interest)',
                  style: const TextStyle(color: Color(0xFFB91C1C), fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Indian Loan Overdue Stages (RBI Rules)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                SizedBox(height: 8),
                Text('• 1–30 Days (SMA-0): NACH bounce fees + late charges; minor CIBIL dip.'),
                SizedBox(height: 5),
                Text('• 31–60 Days (SMA-1): Lender reminders intensify; noticeable credit bureau impact.'),
                SizedBox(height: 5),
                Text('• 61–90 Days (SMA-2): Final warning stage before default. Request formal restructuring.'),
                SizedBox(height: 5),
                Text('• 90+ Days (NPA): Classified as Non-Performing Asset with severe CIBIL impact.'),
                SizedBox(height: 10),
                Text(
                  'Disclaimer: EMI Rescue India is an offline debt planning calculator & educational guide only. It does not offer loans, credit, or lending services.',
                  style: TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboardTab(),
      _buildLoansTab(),
      _buildEscapeTab(),
      _buildRiskTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('EMI Rescue India', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Text('Debt Stress & Loan Escape Planner', style: TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _loans = _defaultSampleLoans());
              _saveData();
            },
            child: const Text('Demo', style: TextStyle(color: Color(0xFF5EEAD4))),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: pages[_tab]),
          if (_bannerReady && _bannerAd != null)
            Container(
              alignment: Alignment.center,
              color: Colors.white,
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            ),
        ],
      ),
      floatingActionButton: (_tab == 0 || _tab == 1)
          ? FloatingActionButton.extended(
              onPressed: () => _openLoanSheet(),
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Add Loan'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.speed), label: 'Stress'),
          NavigationDestination(icon: Icon(Icons.credit_card), label: 'My Loans'),
          NavigationDestination(icon: Icon(Icons.trending_down), label: 'Escape'),
          NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Due & Risk'),
        ],
      ),
    );
  }
}

class _StressGaugePainter extends CustomPainter {
  final double ratio;
  final Color color;
  _StressGaugePainter({required this.ratio, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 14);
    final radius = min(size.width / 2 - 14, size.height - 24);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 16
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, pi, pi, false, bgPaint);

    final fgPaint = Paint()
      ..color = color
      ..strokeWidth = 16
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, pi, pi * (ratio / 100.0), false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _StressGaugePainter old) => old.ratio != ratio || old.color != color;
}

class _DonutPainter extends CustomPainter {
  final double toxic, mid, std;
  _DonutPainter({required this.toxic, required this.mid, required this.std});

  @override
  void paint(Canvas canvas, Size size) {
    final total = toxic + mid + std;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;

    if (total <= 0) {
      stroke.color = const Color(0xFFE2E8F0);
      canvas.drawCircle(center, radius, stroke);
      return;
    }

    double start = -pi / 2;
    for (final seg in [
      (toxic, const Color(0xFFDC2626)),
      (mid, const Color(0xFFF59E0B)),
      (std, const Color(0xFF0F766E)),
    ]) {
      if (seg.$1 <= 0) continue;
      final sweep = (seg.$1 / total) * 2 * pi;
      stroke.color = seg.$2;
      canvas.drawArc(rect, start, sweep, false, stroke);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.toxic != toxic || old.mid != mid || old.std != std;
}

class _PayoffLinePainter extends CustomPainter {
  final List<double> baseSeries;
  final List<double> planSeries;
  _PayoffLinePainter({required this.baseSeries, required this.planSeries});

  @override
  void paint(Canvas canvas, Size size) {
    final maxM = max(max(baseSeries.length - 1, planSeries.length - 1), 1);
    double maxV = 1000;
    for (final v in baseSeries) {
      if (v > maxV) maxV = v;
    }
    for (final v in planSeries) {
      if (v > maxV) maxV = v;
    }

    Offset pt(int i, double v) => Offset(
          10 + (i / maxM) * (size.width - 20),
          size.height - 12 - (v / maxV) * (size.height - 24),
        );

    void drawSeries(List<double> arr, Color col, double width) {
      if (arr.length < 2) return;
      final path = Path()..moveTo(pt(0, arr[0]).dx, pt(0, arr[0]).dy);
      for (int i = 1; i < arr.length; i++) {
        final p = pt(i, arr[i]);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = col
          ..strokeWidth = width
          ..style = PaintingStyle.stroke,
      );
    }

    drawSeries(baseSeries, const Color(0xFFDC2626), 2.0);
    drawSeries(planSeries, const Color(0xFF0F766E), 3.0);
  }

  @override
  bool shouldRepaint(covariant _PayoffLinePainter old) => true;
}
