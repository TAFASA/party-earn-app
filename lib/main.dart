import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Party & Earn App',
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      home: const HomeScreen(userId: "user_101", userName: "Kiya"),
    );
  }
}

// ==========================================
// 1. FUULA JALQABAA (HOME & WALLET SCREEN)
// ==========================================
class HomeScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const HomeScreen({super.key, required this.userId, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _roomController = TextEditingController(text: "room_1");

  @override
  void initState() {
    super.initState();
    _initUserAccount();
  }

  // Fayyadamaan haarawa yoo ta'e Firebase irratti coin 0 banuuf
  Future<void> _initUserAccount() async {
    final docRef = _firestore.collection('users').doc(widget.userId);
    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'userName': widget.userName,
        'coins': 0,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Party & Earn Coins")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Baalaansii Coin agarsiisuuf
            StreamBuilder<DocumentSnapshot>(
              stream: _firestore.collection('users').doc(widget.userId).snapshots(),
              builder: (context, snapshot) {
                int coins = 0;
                if (snapshot.hasData && snapshot.data!.exists) {
                  coins = snapshot.data!.get('coins') ?? 0;
                }
                return Card(
                  color: Colors.deepPurple,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        const Text("Coin Kee Ammaa", style: TextStyle(color: Colors.white70, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text("$coins Coins", style: const TextStyle(color: Colors.amber, fontSize: 32, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WithdrawScreen(userId: widget.userId, currentCoins: coins),
                              ),
                            );
                          },
                          icon: const Icon(Icons.account_balance_wallet),
                          label: const Text("Qarshii Baafadhu (Withdraw)"),
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _roomController,
              decoration: const InputDecoration(
                labelText: "Lakkoofsa Room (Room ID)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PartyRoomScreen(
                      roomId: _roomController.text.trim(),
                      userId: widget.userId,
                      userName: widget.userName,
                    ),
                  ),
                );
              },
              child: const Text("Gara Party Room Seeni (Coin Hojjedhu)", style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 2. PARTY ROOM & COIN EARNING LOGIC
// ==========================================
class PartyRoomScreen extends StatefulWidget {
  final String roomId;
  final String userId;
  final String userName;

  const PartyRoomScreen({
    super.key,
    required this.roomId,
    required this.userId,
    required this.userName,
  });

  @override
  State<PartyRoomScreen> createState() => _PartyRoomScreenState();
}

class _PartyRoomScreenState extends State<PartyRoomScreen> {
  Timer? _coinTimer;

  @override
  void initState() {
    super.initState();
    // Daqiiqaa 1 (sekondii 60) keessatti Coin 10 dabaluuf
    _coinTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      _addCoinsToUser(10);
    });
  }

  Future<void> _addCoinsToUser(int amount) async {
    await FirebaseFirestore.instance.collection('users').doc(widget.userId).update({
      'coins': FieldValue.increment(amount),
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Baga gammadde! +$amount Coins argatteetta!"), duration: const Duration(seconds: 2)),
      );
    }
  }

  @override
  void dispose() {
    _coinTimer?.cancel(); // Yemmuu room keessaa ba'u lakkoofsi ni dhaabbata
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ZegoUIKitPrebuiltLiveAudioRoom(
        appID: 2060158281,  
        appSign: "313f144af076daa0817ab67e875075e6dd8830fb40d6a7582c9fc13fd1ec9bf7",  
        userID: widget.userId,
        userName: widget.userName,
        roomID: widget.roomId,
        config: ZegoUIKitPrebuiltLiveAudioRoomConfig.host(),
      ),
    );
  }
}

// ==========================================
// 3. FUULA KAFFALTII BAAFATAN (WITHDRAWAL)
// ==========================================
class WithdrawScreen extends StatefulWidget {
  final String userId;
  final int currentCoins;

  const WithdrawScreen({super.key, required this.userId, required this.currentCoins});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submitWithdrawal() async {
    int amount = int.tryParse(_amountController.text) ?? 0;
    String account = _phoneController.text.trim();

    if (amount < 1000) {
      _showMsg("Yoo xiqqaate Coin 1000 qabaachuu qabda!");
      return;
    }
    if (amount > widget.currentCoins) {
      _showMsg("Coin gahaa hin qabdu!");
      return;
    }
    if (account.isEmpty) {
      _showMsg("Lakkoofsa Telebirr ykn Baankii galchi!");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Coin fayyadamaa irraa hir'isuu
      await FirebaseFirestore.instance.collection('users').doc(widget.userId).update({
        'coins': FieldValue.increment(-amount),
      });

      // 2. Gaaffii kaffaltii Adminif galmeessuu
      await FirebaseFirestore.instance.collection('withdrawals').add({
        'userId': widget.userId,
        'coins': amount,
        'etbAmount': amount * 0.1, // Fakkeenyaaf: Coin 1000 = 100 ETB
        'account': account,
        'status': 'Pending',
        'requestedAt': FieldValue.serverTimestamp(),
      });

      _showMsg("Gaaffiin kaffaltii ergameera! Yeroo gabaabaatti siif kaffalama.");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showMsg("Dogoggorri uumameera: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Qarshii Baafadhu")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Text("Coin Qabdu: ${widget.currentCoins}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Text("Coin 1,000 = 100 ETB", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Baay'ina Coin baafachuu barbaaddu", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: "Lakkoofsa Telebirr / CBE", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _submitWithdrawal,
                    child: const Text("Gaaffii Kaffaltii Ergi"),
                  )
          ],
        ),
      ),
    );
  }
}
