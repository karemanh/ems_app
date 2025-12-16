// home_page.dart (تم إصلاح الحالة المتوسطة + إضافة جهات الاتصال للزائر)

// 1. Dart & Flutter Imports
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

// 2. Package Imports
import 'package:firebase_database/firebase_database.dart'; // ✅ RTDB
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:shake/shake.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 3. مكتبات الصوت
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'change_password_screen.dart';

class HomePage extends StatefulWidget {
  final String uid;
  final bool isGuest;
  const HomePage({required this.uid, required this.isGuest, super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  // --- State Variables ---

  // SOS state
  bool _sosActive = false;
  int _counter = 5;
  Timer? _timer;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  Position? _currentPos;
  ShakeDetector? _shakeDetector;
  FlutterRingtonePlayer? _player;

  // 🟢 متغيرات الصوت
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isListening = false;
  String _lastWords = "";

  // Contacts
  List<Map<String, String>> _contacts = [];

  // Ambulance Tracking
  bool _isAmbulanceDispatched = false;
  LatLng? _ambulancePos;
  String _eta = "جاري الحساب...";
  // Timer? _ambulanceTimer; // ⬅ لم نعد بحاجة للمؤقت الوهمي

  // ✅ [جديد] متغيرات لتتبع الموقع الحقيقي
  Timer? _locationBroadcastTimer; // لإدارة مؤقت إرسال موقعنا
  StreamSubscription? _ambulanceLocationSubscription; // لإدارة الاستماع لموقع المسعف

  // Navigation Logic
  int _currentIndex = 0;
  late PageController _pageController;

  // User Data
  String get userName {
    if (widget.isGuest) return 'مستخدم زائر';
    return FirebaseAuth.instance.currentUser?.displayName ??
        FirebaseAuth.instance.currentUser?.email?.split('@').first ??
        'مستخدم';
  }

  // --- Lifecycle Methods ---

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);

    _pulseController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.25)
        .animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));
    _pulseController.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _pulseController.reverse();
      } else if (s == AnimationStatus.dismissed && _sosActive) _pulseController.forward();
    });

    _initLocation(); // ✅ (مُحسن)
    _initShake();
    _loadContacts(); // ✅ (RTDB)
    _initSpeech();
  }

  @override
  void dispose() {
    _timer?.cancel();
    // _ambulanceTimer?.cancel(); // ⬅ تم الحذف
    _pulseController.dispose();
    _shakeDetector?.stopListening();
    _player?.stop();
    _pageController.dispose();

    // ✅ [جديد] إيقاف أي عمليات تتبع متبقية
    _locationBroadcastTimer?.cancel();
    _ambulanceLocationSubscription?.cancel();

    super.dispose();
  }

  // ----------------------------------------------------------------
  // ## 1. Core Logic (Location, Contacts, SOS)
  // ----------------------------------------------------------------

  Future<void> _initLocation() async {
    // 1. التحقق من تفعيل الخدمة
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      print('Location services are disabled.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('الرجاء تفعيل خدمات الموقع (GPS)',
                textAlign: TextAlign.right)));
      }
      return;
    }

    // 2. التحقق من الأذونات
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        print('Location permissions are denied');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('تم رفض إذن الموقع.', textAlign: TextAlign.right)));
        }
        return;
      }
    }

    // 3. التحقق من الرفض الدائم
    if (permission == LocationPermission.deniedForever) {
      print('Location permissions are permanently denied');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'تم رفض إذن الموقع بشكل دائم. يرجى تفعيله من الإعدادات.',
                textAlign: TextAlign.right)));
      }
      return;
    }

    // 4. جلب الموقع الحالي
    try {
      _currentPos =
          await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      if (mounted) setState(() {});
    } catch (e) {
      print('Failed to get initial location: $e');
    }

    // 5. الاستماع للتحديثات
    Geolocator.getPositionStream(
            locationSettings:
                const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5))
        .listen((p) {
      if (mounted) setState(() => _currentPos = p);
    });
  }

  void _initShake() {
    if (!kIsWeb) {
      _shakeDetector = ShakeDetector.autoStart(onPhoneShake: () {
        if (!_sosActive) startSos(immediateSelection: true);
      });
    }
  }

  // ✅ [مُعدل] استخدام Realtime Database (RTDB) لجهات الاتصال
  Future<void> _loadContacts() async {
    if (widget.isGuest) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('guest_contacts') ?? '[]';
      final list = jsonDecode(raw) as List;
      setState(() => _contacts = list.map((e) => Map<String, String>.from(e)).toList());
    } else {
      final ref = FirebaseDatabase.instance.ref('users/${widget.uid}/emergency_contacts');

      ref.onValue.listen((DatabaseEvent event) {
        if (event.snapshot.exists && event.snapshot.value != null) {
          final data = event.snapshot.value as Map;
          setState(() => _contacts = data.entries.map((e) {
                final value = e.value as Map;
                return {
                  'id': e.key as String,
                  'name': (value['name'] as String?) ?? '',
                  'phone': (value['phone'] as String?) ?? ''
                };
              }).toList());
        } else {
          setState(() => _contacts = []);
        }
      }, onError: (error) {
        print("Failed to load contacts: $error");
      });
    }
  }

  // ✅✅✅ --- [تم التعديل] --- ✅✅✅
  // (تم إضافة setState للـ Guest)
  Future<void> addContact(Map<String, String> contact) async {
    if (widget.isGuest) {
      _contacts.add(contact);
      final prefs = await SharedPreferences.getInstance();
      prefs.setString('guest_contacts', jsonEncode(_contacts));
      setState(() {}); // ⬅ ⬅ ⬅ هذا السطر مهم للـ Guest
    } else {
      final ref = FirebaseDatabase.instance.ref('users/${widget.uid}/emergency_contacts');
      await ref.push().set({'name': contact['name'], 'phone': contact['phone']});
    }
  }

  // ✅✅✅ --- [تم التعديل] --- ✅✅✅
  // (تم إضافة setState للـ Guest)
  Future<void> removeContact(String idOrPhone) async {
    if (widget.isGuest) {
      _contacts.removeWhere((c) => c['phone'] == idOrPhone);
      final prefs = await SharedPreferences.getInstance();
      prefs.setString('guest_contacts', jsonEncode(_contacts));
      setState(() {}); // ⬅ ⬅ ⬅ هذا السطر مهم للـ Guest
    } else {
      // "idOrPhone" هو الـ ID (push key)
      final ref = FirebaseDatabase.instance.ref('users/${widget.uid}/emergency_contacts/$idOrPhone');
      await ref.remove();
    }
  }

  // --- 🟢 دوال الصوت ---
  // (دوال _initSpeech, _startListening, _stopListening, _speak تبقى كما هي)
  void _initSpeech() async {
    await _speechToText.initialize();
    await _flutterTts.setLanguage("ar-JO"); // تحديد اللهجة (اختياري)
    await _flutterTts.setPitch(1.0);
  }

  void _startListening() async {
    if (!_isListening) {
      bool available = await _speechToText.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speechToText.listen(
          onResult: (result) {
            setState(() {
              _lastWords = result.recognizedWords;
            });
            // التحقق من الكلمات المفتاحية
            if (_lastWords.contains("مساعدة") ||
                _lastWords.contains("حادث") ||
                _lastWords.toLowerCase().contains("help") ||
                _lastWords.toLowerCase().contains("sos")) {
              _stopListening();
              if (!_sosActive) {
                startSos(immediateSelection: true); // تفعيل SOS
              }
            }
          },
          localeId: "ar-JO", // الاستماع بالعربية (الأردن)
        );
      }
    }
  }

  void _stopListening() {
    _speechToText.stop();
    setState(() => _isListening = false);
  }

  Future<void> _speak(String text) async {
    if (kIsWeb) return; // TTS لا يعمل جيداً على الويب
    await _flutterTts.speak(text);
  }

  // --- دوال SOS ---

  void startSos({bool immediateSelection = false}) {
    if (_sosActive) return;
    setState(() {
      _sosActive = true;
      _counter = 5;
    });
    _pulseController.forward();

    if (!kIsWeb) {
      _player = FlutterRingtonePlayer();
      _player!.play(
          android: AndroidSounds.alarm,
          ios: IosSounds.alarm,
          looping: true,
          asAlarm: true);
    }

    if (immediateSelection) {
      _showEmergencySelection(canCancel: true);
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() {
        if (_counter > 0) {
          _counter--;
        } else {
          _timer?.cancel();
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          // (سيتم الاستدعاء من النافذة المنبثقة، ولكن هذا احتياطي)
          _handleEmergencyResponse(critical: true, autoTriggered: true);
        }
      });
    });
  }

  void stopSos() {
    _timer?.cancel();
    _player?.stop();
    _player = null;
    _pulseController.stop();
    _pulseController.reset();

    // ✅ [جديد] إيقاف إرسال الموقع وإيقاف الاستماع
    _locationBroadcastTimer?.cancel();
    _ambulanceLocationSubscription?.cancel();

    setState(() {
      _sosActive = false;
      _counter = 5;
      if (_isAmbulanceDispatched) {
        _isAmbulanceDispatched = false;
        _eta = "جاري الحساب..."; // إعادة تعيين الرسالة
      }
    });
  }

  // ✅✅✅ --- [تم التعديل] --- ✅✅✅
  // (تم إضافة else لإظهار نافذة الإسعافات)
  void _handleEmergencyResponse({required bool critical, bool autoTriggered = false}) {
    _speak("تم إرسال البلاغ. المساعدة قادمة.");

    // 1. إنشاء البلاغ (للحالتين)
    _createEmergencyRequest(critical: critical);

    // 2. إرسال تنبيهات للعائلة (للحالتين)
    _sendSosToContacts(critical: critical);

    // 3. تحديد الإجراء بناءً على الحالة
    if (critical) {
      // حالة حرجة: اتصل بالرقم 193
      launchUrl(Uri.parse('tel:193'));
    } else {
      // ✅ حالة متوسطة: أظهر الإسعافات الأولية
      _showFirstAidInstructions();
    }

    // 4. إيقاف العداد والصوت
    stopSos();
  }

  Future<void> policeAction() async {
    HapticFeedback.mediumImpact();
    if (!kIsWeb) {
      FlutterRingtonePlayer().play(
          android: AndroidSounds.notification, ios: IosSounds.glass, looping: false);
    }
    await launchUrl(Uri.parse('tel:911')); // يمكنك تغييره إلى 190
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Calling Police...')));
    }
  }

  Future<void> fireAction() async {
    HapticFeedback.mediumImpact();
    if (!kIsWeb) {
      FlutterRingtonePlayer().play(
          android: AndroidSounds.notification, ios: IosSounds.glass, looping: false);
    }
    await launchUrl(Uri.parse('tel:193')); // (193 هو للدفاع المدني/الإطفاء)
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Calling Fire Department...')));
    }
  }

  Future<void> _sendSosToContacts({required bool critical}) async {
    final locText = _currentPos != null
        ? 'http://googleusercontent.com/maps/google.com/0{_currentPos!.latitude},${_currentPos!.longitude}'
        : 'Location unknown';
    final typeText =
        critical ? '🚨 حالة حرجة جداً! خطر على الحياة' : '⚠ بحاجة مساعدة غير حرجة (إسعافات أولية)';
    final msg = Uri.encodeComponent('$typeText\nموقعي: $locText');

    if (_contacts.isEmpty) {
      final genericSms = Uri.parse('sms:?body=$msg');
      if (await canLaunchUrl(genericSms)) {
        await launchUrl(genericSms, mode: LaunchMode.externalApplication);
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('No contacts. Opening generic SMS.')));
      }
      return;
    }

    for (var c in _contacts) {
      final phone = c['phone']!.replaceAll('+', '');
      final wa = Uri.parse('https://wa.me/$phone?text=$msg');
      if (await canLaunchUrl(wa)) {
        await launchUrl(wa, mode: LaunchMode.externalApplication);
      } else {
        final sms = Uri.parse('sms:${c['phone']}?body=$msg');
        await launchUrl(sms, mode: LaunchMode.externalApplication);
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Emergency messages started (WhatsApp/SMS opened).')));
    }
    _showCallingScreen(emergency: critical);
  }

  // --- ✅ [جديد] دوال تتبع الموقع وإرسال البلاغ ---

  // ✅ [جديدة] دالة لإنشاء بلاغ طوارئ كامل في قاعدة البيانات
  // هذا البلاغ هو ما سيراه "السيرفر" أو "المسعف"
  Future<void> _createEmergencyRequest({required bool critical}) async {
    if (widget.isGuest || _currentPos == null) {
      print("Guest user or location unknown. Cannot create RTDB request.");
      return;
    }

    String userId = widget.uid;
    DatabaseReference ref = FirebaseDatabase.instance.ref('emergency_requests/$userId');

    String status = critical ? "critical" : "normal";

    try {
      await ref.set({
        'status': status, // ⬅ 1. إرسال نوع الحالة (حرجة أو عادية)
        'latitude': _currentPos!.latitude,   // ⬅ 2. إرسال الموقع الأولي
        'longitude': _currentPos!.longitude,
        'timestamp': ServerValue.timestamp, // ⬅ 3. إرسال الوقت
        'assignedParamedic': null, // ⬅ 4. السيرفر سيقوم بملء هذا الحقل
        'patientId': userId,
      });
      print("Emergency request created with status: $status");

      // بعد إنشاء البلاغ، نبدأ بإرسال موقعنا المباشر (كما كنا نفعل)
      _startLocationBroadcast(userId);
      
      // ونبدأ بالاستماع لرد السيرفر (لمعرفة من هو المسعف)
      _listenForParamedicAssignment(userId);

    } catch (e) {
      print("Failed to create emergency request: $e");
    }
  }
  
  // ✅ [جديدة] دالة للاستماع للطلب الذي أرسلناه
  // تنتظر من السيرفر أن يعين مسعفاً لهذا البلاغ
  void _listenForParamedicAssignment(String userId) {
    DatabaseReference requestRef = FirebaseDatabase.instance.ref('emergency_requests/$userId');

    // (إلغاء الاستماع القديم إذا كان موجوداً)
    _ambulanceLocationSubscription?.cancel(); 
    
    _ambulanceLocationSubscription = requestRef.onValue.listen((event) {
      if (event.snapshot.exists && event.snapshot.value != null) {
        final data = event.snapshot.value as Map;
        
        // نبحث عن حقل 'assignedParamedic'
        final paramedicId = data['assignedParamedic'] as String?;

        if (paramedicId != null) {
          // ⬅ تم العثور على مسعف!
          print("Paramedic assigned: $paramedicId");
          
          setState(() {
             _isAmbulanceDispatched = true;
             _eta = "المسعف قادم...";
          });
          
          // الآن نبدأ بتتبعه على الخريطة
          // هذه هي الدالة الحقيقية التي طلبها
          _startAmbulanceListener(paramedicId); 
          
          // (اختياري) يمكن إيقاف الاستماع هنا لأننا وجدنا المسعف
          _ambulanceLocationSubscription?.cancel();
        }
      }
    }, onError: (error) {
       print("Failed to listen for paramedic assignment: $error");
    });
  }


  // هذه الدالة ترسل موقع المستخدم (المريض) إلى قاعدة البيانات
  void _startLocationBroadcast(String userId) {
    _locationBroadcastTimer?.cancel(); // إلغاء المؤقت القديم
    print("Starting location broadcast for user: $userId");

    _locationBroadcastTimer = Timer.periodic(Duration(seconds: 5), (timer) async {
      try {
        Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);

        // نقوم بتحديث الموقع الحالي في الـ State أيضاً
        if(mounted) setState(() => _currentPos = position);

        DatabaseReference ref =
            FirebaseDatabase.instance.ref('locations/$userId');

        await ref.set({
          'latitude': position.latitude,
          'longitude': position.longitude,
          'timestamp': DateTime.now().toIso8601String(),
        });
        print("Location broadcasted: ${position.latitude}, ${position.longitude}");
      } catch (e) {
        print("Failed to get/broadcast location: $e");
      }
    });
  }

  // هذه الدالة تستمع لموقع المسعف من قاعدة البيانات
  void _startAmbulanceListener(String paramedicId) {
    // (إلغاء الاستماع القديم إذا كان موجوداً)
    _ambulanceLocationSubscription?.cancel(); 
    print("Starting to listen for paramedic: $paramedicId");

    DatabaseReference ref = FirebaseDatabase.instance.ref('locations/$paramedicId');

    _ambulanceLocationSubscription = ref.onValue.listen((event) {
      if (event.snapshot.exists && event.snapshot.value != null) {
        final data = event.snapshot.value as Map;
        final lat = data['latitude'] as double?;
        final lng = data['longitude'] as double?;

        if (lat != null && lng != null) {
          setState(() {
            // تحديث الماركر على الخريطة
            _isAmbulanceDispatched = true; // تأكيد أننا نتتبع
            _ambulancePos = LatLng(lat, lng);
            
            // (اختياري) يمكنك حساب المسافة/الوقت هنا
             _eta = "المسعف في الطريق..."; 
            
            print("Ambulance location updated: $lat, $lng");
          });
        }
      }
    }, onError: (error) {
      print("Failed to track ambulance: $error");
      setState(() {
        _eta = "خطأ في التتبع";
      });
    });
  }

  // ----------------------------------------------------------------
  // ## 2. UI Modals (Popups)
  // ----------------------------------------------------------------
  // (دوال النوافذ المنبثقة: _showEmergencySelection, _showCallingScreen, _showFirstAidInstructions, openContactsModal)
  
  void _showEmergencySelection({required bool canCancel}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
              contentPadding: const EdgeInsets.all(0),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('حالة طوارئ',
                            style:
                                TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.red)),
                        if (canCancel && _counter > 0)
                          TextButton.icon(
                            icon: const Icon(Icons.close, color: Colors.grey),
                            label: Text('إلغاء ($_counter)',
                                style: const TextStyle(color: Colors.red)),
                            onPressed: () {
                              stopSos();
                              Navigator.of(context).pop();
                            },
                          )
                        else if (!canCancel)
                          const Icon(Icons.warning_amber_rounded, color: Colors.red),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                            _handleEmergencyResponse(critical: true);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(15.0),
                            decoration: BoxDecoration(
                              color: Colors.red.shade700,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.flash_on, color: Colors.white),
                                SizedBox(width: 10),
                                Expanded(
                                    child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('حالة حرجة',
                                        style: TextStyle(
                                            color: Colors.white, fontWeight: FontWeight.bold)),
                                    Text('خطر على الحياة - اتصال فوري بجهات الطوارئ',
                                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                                  ],
                                )),
                                Icon(Icons.warning_amber_rounded, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                            _handleEmergencyResponse(critical: false);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(15.0),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade700,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.phone, color: Colors.white),
                                SizedBox(width: 10),
                                Expanded(
                                    child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('حالة متوسطة',
                                        style: TextStyle(
                                            color: Colors.white, fontWeight: FontWeight.bold)),
                                    Text('غير مهددة للحياة - إرسال تنبيهات للعائلة',
                                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                                  ],
                                )),
                                Icon(Icons.access_time, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCallingScreen({required bool emergency}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            title: const Text('جاري الاتصال بجهات الطوارئ', textAlign: TextAlign.right),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.phone_in_talk, color: Colors.red, size: 80),
                const SizedBox(height: 20),
                const Text('تم إرسال تنبيه عاجل!',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.red)),
                Text(
                  emergency ? 'طوارئ جداً - أولوية عالية' : 'طوارئ - أولوية متوسطة',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 30),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق'))
            ]);
      },
    );
  }

  void _showFirstAidInstructions() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('خطوات هامة', textAlign: TextAlign.right),
          content: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '⚠ ابق هادئاً، المسعف قادم في الطريق إليك.',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 15),
                Text(
                  'لقد قمنا بإرسال تنبيه بحالة "عادية" إلى جهات الاتصال والمسعف الأقرب. يرجى الانتظار في مكان آمن.',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.right,
                ),
                SizedBox(height: 10),
                Text(
                  'يمكنك التوجه لصفحة "الملف الطبي" في الأسفل للاطلاع على تعليمات إسعاف أولية مفصلة حسب الحالة.',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 13),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // (لا نفعل شيئاً هنا، لأن التتبع الحقيقي بدأ بالفعل)
              },
              child: const Text('حسناً'), 
            ),
          ],
        );
      },
    );
  }

  void openContactsModal() {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) {
          final nameCtl = TextEditingController();
          final phoneCtl = TextEditingController();
          return StatefulBuilder(builder: (context, setStateModal) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SizedBox(
                height: 420,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    const Text('Emergency Contacts',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _contacts.isEmpty
                          ? const Center(child: Text('No contacts yet.'))
                          : ListView.builder(
                              itemCount: _contacts.length,
                              itemBuilder: (c, i) {
                                final ct = _contacts[i];
                                return ListTile(
                                  leading: const Icon(Icons.person),
                                  title: Text(ct['name'] ?? ''),
                                  subtitle: Text(ct['phone'] ?? ''),
                                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                    IconButton(
                                        icon: const Icon(Icons.message),
                                        onPressed: () async {
                                          final locUrl = _currentPos != null
                                              ? 'http://googleusercontent.com/maps/google.com/0{_currentPos!.latitude},${_currentPos!.longitude}'
                                              : 'unknown location';
                                          final encoded = Uri.encodeComponent(
                                              'Emergency! Please help. My location: $locUrl');
                                          final smsUri =
                                              Uri.parse('sms:${ct['phone']}?body=$encoded');
                                          if (await canLaunchUrl(smsUri)) await launchUrl(smsUri);
                                        }),
                                    IconButton(
                                        icon: const Icon(Icons.delete),
                                        onPressed: () async {
                                          final idToRemove = widget.isGuest
                                              ? (ct['phone'] ?? '') 
                                              : (ct['id'] ?? ''); 
                                          if (idToRemove.isEmpty) return;
                                          await removeContact(idToRemove);
                                        }),
                                  ]),
                                );
                              }),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Row(children: [
                        Expanded(
                            child: TextField(
                                controller: nameCtl,
                                decoration: const InputDecoration(hintText: 'Name'))),
                        const SizedBox(width: 8),
                        Expanded(
                            child: TextField(
                                controller: phoneCtl,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(hintText: 'Phone (+962...)'))),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: ElevatedButton.icon(
                          onPressed: () async {
                            final nm = nameCtl.text.trim();
                            final ph = phoneCtl.text.trim();
                            if (nm.isEmpty || ph.isEmpty) return;
                            await addContact({'name': nm, 'phone': ph});
                            nameCtl.clear();
                            phoneCtl.clear();
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Add Contact')),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          });
        });
  }


  // ----------------------------------------------------------------
  // ## 3. UI Builder Widgets
  // ----------------------------------------------------------------
  
  Widget _circularServiceBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 4))
              ],
            ),
            child: Center(
              child: Icon(icon, color: Colors.white, size: 35),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(label,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }

  Widget _buildEmergencyPage(BuildContext context, double sosSize, BoxConstraints constraints) {
    List<Marker> mapMarkers = [
      if (_currentPos != null)
        Marker(
            point: LatLng(_currentPos!.latitude, _currentPos!.longitude),
            width: 80,
            height: 80,
            child: const Icon(Icons.location_on, size: 36, color: Colors.red)),
      if (_isAmbulanceDispatched && _ambulancePos != null)
        Marker(
          point: _ambulancePos!,
          width: 80,
          height: 80,
          child: Icon(Icons.local_hospital_rounded,
              size: 36, color: Colors.blue), // تم تغيير اللون للأزرق دائماً
        ),
    ];

    Widget buildAlertCard({
      required String text,
      required Color backgroundColor,
      required Color iconColor,
      required IconData icon,
      String? subtitle,
    }) {
      return Card(
        elevation: 0,
        color: backgroundColor,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: iconColor.withOpacity(0.3))),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: ListTile(
          leading: Icon(icon, color: iconColor, size: 28),
          title: Text(text,
              style: TextStyle(fontWeight: FontWeight.bold, color: iconColor.withOpacity(0.9))),
          subtitle: subtitle != null
              ? Text(subtitle, style: TextStyle(color: iconColor.withOpacity(0.7)))
              : null,
          trailing: (subtitle != null) ? null : const Icon(Icons.arrow_forward_ios, size: 14),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 10),
          buildAlertCard(
            text: 'في حالة الطوارئ المهددة للحياة، اتصل ب 193 فوراً.',
            backgroundColor: const Color(0xFFFFF0F0),
            iconColor: const Color(0xFFD90000),
            icon: Icons.warning_amber_rounded,
          ),
          buildAlertCard(
            text: 'مرحباً بعودتك, $userName!',
            subtitle: 'آخر تسجيل دخول: 11/12/2025',
            backgroundColor: const Color(0xFFEBF5FF),
            iconColor: const Color(0xFF0056B3),
            icon: Icons.person_outline,
          ),
          const SizedBox(height: 20),

          // --- SOS Button ---
          GestureDetector(
            onTap: () {
              if (!_sosActive) {
                startSos(immediateSelection: true);
              } else {
                stopSos();
              }
            },
            child: AnimatedBuilder(
              animation: _pulseController,
              child: Container(
                width: sosSize,
                height: sosSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                      colors: [Color(0xFFFF6B6B), Color(0xFFCF2330)], focal: Alignment.center),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.red.withOpacity(0.35),
                        blurRadius: _sosActive ? 40 : 20,
                        spreadRadius: _sosActive ? 12 : 6)
                  ],
                ),
                child: Center(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('SOS',
                      style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(_sosActive ? '$_counter' : 'Tap to activate',
                      style: const TextStyle(color: Colors.white70)),
                ])),
              ),
              builder: (ctx, child) {
                final scale = _sosActive ? _pulseAnim.value : 1.0;
                return Transform.scale(scale: scale, child: child);
              },
            ),
          ),
          const SizedBox(height: 40),

          // --- 🟢 (الأزرار الدائرية - عمودياً) ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              children: [
                _circularServiceBtn(Icons.local_police, 'Police', Colors.blue.shade400, () {
                  policeAction();
                }),
                const SizedBox(height: 20),
                _circularServiceBtn(Icons.family_restroom, 'Family', Colors.green.shade400, () {
                  openContactsModal();
                }),
                const SizedBox(height: 20),
                _circularServiceBtn(Icons.local_fire_department, 'Fire', Colors.orange.shade400,
                    () {
                  fireAction();
                }),
              ],
            ),
          ),
          const SizedBox(height: 30),

          // --- 🟢 [جديد] زر المايكروفون ---
          FloatingActionButton(
            onPressed: _isListening ? _stopListening : _startListening,
            backgroundColor: _isListening ? Colors.red.shade700 : Colors.grey[700],
            child: Icon(_isListening ? Icons.mic_off : Icons.mic, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            _isListening ? "جاري الاستماع..." : "اضغط للاستغاثة الصوتية",
            style: TextStyle(color: Colors.grey[700]),
          ),

          const SizedBox(height: 30),

          // --- Ambulance Status ---
          if (_isAmbulanceDispatched)
            Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(bottom: 10, left: 16, right: 16),
              decoration: BoxDecoration(
                  color: Colors.yellow.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.alarm_on, color: Colors.amber),
                  const SizedBox(width: 8),
                  Text('المسعف قادم! الحالة: $_eta', // تم تغيير النص
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
                ],
              ),
            ),

          // --- Map View ---
          Container(
            width: constraints.maxWidth * 0.9,
            height: 250,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _currentPos == null
                  ? const Center(child: Text('جاري تحديد الموقع...'))
                  : FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(_currentPos!.latitude, _currentPos!.longitude),
                        initialZoom: 15.0,
                        interactionOptions: InteractionOptions(
                            flags: _isAmbulanceDispatched
                                ? InteractiveFlag.none
                                : InteractiveFlag.all),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                        ),
                        MarkerLayer(markers: mapMarkers),
                        if (_isAmbulanceDispatched &&
                            _ambulancePos != null &&
                            _currentPos != null)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: [
                                  LatLng(_currentPos!.latitude, _currentPos!.longitude),
                                  _ambulancePos!
                                ],
                                color: Colors.blue,
                                strokeWidth: 4.0,
                              ),
                            ],
                          ),
                      ],
                    ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: Text(
              _currentPos != null
                  ? 'موقعي: Lat: ${_currentPos!.latitude.toStringAsFixed(4)}, Lng: ${_currentPos!.longitude.toStringAsFixed(4)}'
                  : 'جاري تحديد الموقع...',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildFirstAidPage() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.medical_services_outlined, size: 100, color: Colors.blue),
          SizedBox(height: 20),
          Text('صفحة الإسعافات',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          Padding(
            padding: EdgeInsets.all(16.0),
            child: Text('هنا ستظهر الإرشادات والتعليمات الخاصة بالإسعافات الأولية.',
                style: TextStyle(color: Colors.grey), textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicalProfilePage() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 100, color: Colors.pink),
          SizedBox(height: 20),
          Text('صفحة الملف الطبي',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
                'هنا ستظهر السجلات الطبية، فصيلة الدم، الحساسية، وجهات الاتصال للطوارئ.',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsPage() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.settings_outlined, size: 100, color: Colors.grey),
            const SizedBox(height: 20),
            const Text('صفحة الإعدادات',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Text(
              'إدارة الحساب وتفضيلات التطبيق.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              icon: const Icon(Icons.lock_outline),
              label: const Text('تغيير كلمة المرور'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueGrey,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChangePasswordScreen()),
                );
              },
            ),
            const SizedBox(height: 20),
            if (!widget.isGuest)
              ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  Navigator.of(context, rootNavigator: true).pushReplacementNamed('/role_selection');
                },
                icon: const Icon(Icons.logout),
                label: const Text('تسجيل الخروج'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------------
  // ## 4. Main Build Method
  // ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final sosSize = 170.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          [
            'مرحباً, $userName', // 0: الطوارئ
            'إسعافات أولية', // 1: إسعافات
            'الملف الطبي', // 2: ملف طبي
            'الإعدادات' // 3: إعدادات
          ][_currentIndex],
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          if (_currentIndex == 2 || _currentIndex == 3)
            IconButton(
              icon: const Icon(Icons.people_outline),
              onPressed: openContactsModal,
              tooltip: 'إدارة جهات الاتصال',
            ),
          if (_currentIndex == 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Chip(
                label: const Text('متصل',
                    style: TextStyle(
                        color: Color(0xFF006400), fontWeight: FontWeight.bold)),
                backgroundColor: const Color(0xFFE6F7E6),
                avatar: const Icon(Icons.wifi, color: Color(0xFF006400), size: 16),
              ),
            )
        ],
      ),

      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        children: [
          // 0: الطوارئ
          LayoutBuilder(
            builder: (context, constraints) {
              return _buildEmergencyPage(context, sosSize, constraints);
            },
          ),
          // 1: إسعافات
          _buildFirstAidPage(),
          // 2: ملف طبي
          _buildMedicalProfilePage(),
          // 3: إعدادات
          _buildSettingsPage(),
        ],
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
            _pageController.jumpToPage(index);
          });
        },
        indicatorColor: Colors.red.shade50,
        backgroundColor: Colors.white,
        elevation: 2,
        height: 70,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: Colors.red),
            label: 'الطوارئ',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services, color: Colors.red),
            label: 'إسعافات',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite, color: Colors.red),
            label: 'ملف طبي',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings, color: Colors.red),
            label: 'إعدادات',
          ),
        ],
      ),
    );
  }
}