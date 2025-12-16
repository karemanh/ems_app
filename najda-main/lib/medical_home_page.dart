import 'package:flutter/material.dart';

void main() {
  runApp(const MedicalFileApp());
}

class MedicalFileApp extends StatelessWidget {
  const MedicalFileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ملف طبي',
      debugShowCheckedModeBanner: false,
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MedicalHomePage(),
      ),
    );
  }
}

class MedicalHomePage extends StatefulWidget {
  const MedicalHomePage({super.key});

  @override
  State<MedicalHomePage> createState() => _MedicalHomePageState();
}

class _MedicalHomePageState extends State<MedicalHomePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ScrollControllers لكل تبويبة
  final ScrollController _scrollControllerTab1 = ScrollController();
  final ScrollController _scrollControllerTab2 = ScrollController();
  final ScrollController _scrollControllerTab3 = ScrollController();
  final ScrollController _scrollControllerTab4 = ScrollController();

  bool showBackToTopTab1 = false;
  bool showBackToTopTab2 = false;
  bool showBackToTopTab3 = false;
  bool showBackToTopTab4 = false;

  // Tab 1 controllers
  final TextEditingController fullNameCtrl = TextEditingController();
  final TextEditingController ageCtrl = TextEditingController();
  final TextEditingController dobCtrl = TextEditingController();
  final TextEditingController bloodTypeCtrl = TextEditingController();
  final TextEditingController chronicDiseasesCtrl = TextEditingController();
  final TextEditingController allergiesCtrl = TextEditingController();
  final TextEditingController importantMedsCtrl = TextEditingController();
  final TextEditingController importantMedsListCtrl = TextEditingController();

  // Tab 2 controllers
  final TextEditingController weightCtrl = TextEditingController();
  final TextEditingController surgeriesCtrl = TextEditingController();
  final TextEditingController lastHbA1cCtrl = TextEditingController();
  final TextEditingController lastLFTCtrl = TextEditingController();
  final TextEditingController notesCtrl = TextEditingController();

  // Tab 3 controllers
  final TextEditingController chronicDetailsCtrl = TextEditingController();
  final TextEditingController previousOpsCtrl = TextEditingController();
  final TextEditingController injuriesCtrl = TextEditingController();
  final TextEditingController otherMedsCtrl = TextEditingController();
  final TextEditingController lastCheckDateCtrl = TextEditingController();

  // Tab 4 states
  bool showHospitals = true;
  bool showMedLab = true;
  bool showFamilyDoctor = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // إضافة listeners للScrollControllers لإظهار زر العودة للأعلى
    _scrollControllerTab1.addListener(() {
      if (_scrollControllerTab1.offset > 200 && !showBackToTopTab1) {
        setState(() => showBackToTopTab1 = true);
      } else if (_scrollControllerTab1.offset <= 200 && showBackToTopTab1) {
        setState(() => showBackToTopTab1 = false);
      }
    });

    _scrollControllerTab2.addListener(() {
      if (_scrollControllerTab2.offset > 200 && !showBackToTopTab2) {
        setState(() => showBackToTopTab2 = true);
      } else if (_scrollControllerTab2.offset <= 200 && showBackToTopTab2) {
        setState(() => showBackToTopTab2 = false);
      }
    });

    _scrollControllerTab3.addListener(() {
      if (_scrollControllerTab3.offset > 200 && !showBackToTopTab3) {
        setState(() => showBackToTopTab3 = true);
      } else if (_scrollControllerTab3.offset <= 200 && showBackToTopTab3) {
        setState(() => showBackToTopTab3 = false);
      }
    });

    _scrollControllerTab4.addListener(() {
      if (_scrollControllerTab4.offset > 200 && !showBackToTopTab4) {
        setState(() => showBackToTopTab4 = true);
      } else if (_scrollControllerTab4.offset <= 200 && showBackToTopTab4) {
        setState(() => showBackToTopTab4 = false);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollControllerTab1.dispose();
    _scrollControllerTab2.dispose();
    _scrollControllerTab3.dispose();
    _scrollControllerTab4.dispose();

    fullNameCtrl.dispose();
    ageCtrl.dispose();
    dobCtrl.dispose();
    bloodTypeCtrl.dispose();
    chronicDiseasesCtrl.dispose();
    allergiesCtrl.dispose();
    importantMedsCtrl.dispose();
    importantMedsListCtrl.dispose();
    weightCtrl.dispose();
    surgeriesCtrl.dispose();
    lastHbA1cCtrl.dispose();
    lastLFTCtrl.dispose();
    notesCtrl.dispose();
    chronicDetailsCtrl.dispose();
    previousOpsCtrl.dispose();
    injuriesCtrl.dispose();
    otherMedsCtrl.dispose();
    lastCheckDateCtrl.dispose();
    super.dispose();
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF7F7F9),
      prefixIcon: Icon(icon, color: Colors.grey[700]),
      contentPadding: const EdgeInsets.symmetric(vertical: 18.0, horizontal: 16.0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.0),
        borderSide: BorderSide.none,
      ),
    );
  }

  void _save(String tabName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم حفظ المعلومات - $tabName'),
        backgroundColor: Colors.red[400],
      ),
    );
  }

  Widget saveButton(VoidCallback onTap, {String text = 'حفظ المعلومات'}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red[400],
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // =======================
  // تبويبات مع Scrollbar وزر العودة للأعلى
  // =======================
  Widget buildTab(ScrollController controller, bool showBackToTop, Widget content) {
    return Stack(
      children: [
        Scrollbar(
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          controller: controller,
          child: SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: content,
          ),
        ),
        if (showBackToTop)
          Positioned(
            bottom: 20,
            right: 20,
            child: FloatingActionButton(
              onPressed: () {
                controller.animateTo(
                  0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut,
                );
              },
              backgroundColor: Colors.red[400],
              child: const Icon(Icons.arrow_upward),
            ),
          ),
      ],
    );
  }

  Widget tabOne() {
    return buildTab(
      _scrollControllerTab1,
      showBackToTopTab1,
      Column(
        children: [
          TextField(controller: fullNameCtrl, decoration: inputDecoration('أدخل الاسم الكامل', Icons.person)),
          const SizedBox(height: 12),
          TextField(controller: ageCtrl, keyboardType: TextInputType.number, decoration: inputDecoration('العمر', Icons.cake)),
          TextField(controller: dobCtrl, decoration: inputDecoration('تاريخ الميلاد (dd/mm/yyyy)', Icons.calendar_today)),
          TextField(controller: bloodTypeCtrl, decoration: inputDecoration('فصيلة الدم', Icons.bloodtype)),
          TextField(controller: chronicDiseasesCtrl, decoration: inputDecoration('الأمراض المزمنة', Icons.local_hospital)),
          TextField(controller: allergiesCtrl, decoration: inputDecoration('الحساسية من الأدوية', Icons.report_problem)),
          TextField(controller: importantMedsCtrl, decoration: inputDecoration('الأدوية الحالية المهمة', Icons.medication), maxLines: 2),
          TextField(controller: importantMedsListCtrl, decoration: inputDecoration('قائمة الأدوية التي تتناولها حاليا (قائمة)', Icons.list), maxLines: 3),
          const SizedBox(height: 20),
          saveButton(() => _save('معلومات طبية أساسية')),
        ],
      ),
    );
  }

  Widget tabTwo() {
    return buildTab(
      _scrollControllerTab2,
      showBackToTopTab2,
      Column(
        children: [
          TextField(controller: weightCtrl, keyboardType: TextInputType.number, decoration: inputDecoration('الوزن الحالي (كجم)', Icons.monitor_weight)),
          TextField(controller: surgeriesCtrl, decoration: inputDecoration('العمليات الجراحية السابقة', Icons.healing), maxLines: 2),
          TextField(controller: lastHbA1cCtrl, decoration: inputDecoration('آخر تحليل مهم - سكر تراكمي (HbA1c)', Icons.bubble_chart)),
          TextField(controller: lastLFTCtrl, decoration: inputDecoration('آخر تحليل كبد (LFT أو ملاحظة)', Icons.biotech)),
          TextField(controller: notesCtrl, decoration: inputDecoration('ملاحظات طبية أو تعليمات خاصة', Icons.description), maxLines: 4),
          const SizedBox(height: 20),
          saveButton(() => _save('معلومات مساعدة طبية')),
        ],
      ),
    );
  }

  Widget tabThree() {
    return buildTab(
      _scrollControllerTab3,
      showBackToTopTab3,
      Column(
        children: [
          TextField(controller: chronicDetailsCtrl, decoration: inputDecoration('جميع الأمراض المزمنة بالتفاصيل', Icons.error_outline), maxLines: 3),
          TextField(controller: previousOpsCtrl, decoration: inputDecoration('العمليات السابقة مع السنوات', Icons.history_edu), maxLines: 3),
          TextField(controller: injuriesCtrl, decoration: inputDecoration('الإصابات أو الحوادث السابقة', Icons.warning_amber_rounded), maxLines: 2),
          TextField(controller: otherMedsCtrl, decoration: inputDecoration('أدوية أخرى تتناولها', Icons.medication_liquid), maxLines: 2),
          TextField(controller: lastCheckDateCtrl, decoration: inputDecoration('تاريخ آخر فحص أو متابعة', Icons.event_available)),
          const SizedBox(height: 20),
          saveButton(() => _save('السجل الطبي')),
        ],
      ),
    );
  }

  Widget bottomTabFour() {
    return buildTab(
      _scrollControllerTab4,
      showBackToTopTab4,
      Container(
        height: 350,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('اختيار الجهات الطبية لعرض بياناتك',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red[600])),
            CheckboxListTile(
              value: showHospitals,
              onChanged: (val) {
                setState(() => showHospitals = val ?? false);
              },
              title: const Text('جميع المستشفيات في الأردن'),
              secondary: const Icon(Icons.local_hospital, color: Colors.blue),
            ),
            CheckboxListTile(
              value: showMedLab,
              onChanged: (val) {
                setState(() => showMedLab = val ?? false);
              },
              title: const Text('مختبرات ميد بلاب'),
              secondary: const Icon(Icons.biotech, color: Colors.green),
            ),
            CheckboxListTile(
              value: showFamilyDoctor,
              onChanged: (val) {
                setState(() => showFamilyDoctor = val ?? false);
              },
              title: const Text('طبيب العائلة / العيادة الخاصة'),
              secondary: const Icon(Icons.medical_services, color: Colors.orange),
            ),
            const SizedBox(height: 20),
            saveButton(() => _save('عرض الملف الطبي'), text: 'عرض الملف الطبي'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color tab1Color = const Color(0xFFFFA8B0);
    final Color tab2Color = const Color(0xFFBEE9F8);
    final Color tab3Color = const Color(0xFFDFF7E2);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
              child: Row(
                children: [
                  Icon(Icons.favorite, color: Colors.red[400], size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Center(
                      child: Text('ملف طبي', style: TextStyle(color: Colors.red[600], fontSize: 24, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 38),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: TabBar(
                controller: _tabController,
                indicator: UnderlineTabIndicator(borderSide: BorderSide(width: 3.0, color: Colors.red[300]!),
                insets: const EdgeInsets.symmetric(horizontal: 6.0)),
                labelPadding: const EdgeInsets.symmetric(vertical: 6.0),
                tabs: const [
                  Text('معلومات طبية أساسية', style: TextStyle(fontWeight: FontWeight.w600)),
                  Text('معلومات مساعدة', style: TextStyle(fontWeight: FontWeight.w600)),
                  Text('السجل الطبي', style: TextStyle(fontWeight: FontWeight.w600)),
                ],
                labelColor: Colors.black87,
                unselectedLabelColor: Colors.grey,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        Column(children: [Container(height: 6, color: tab1Color), Expanded(child: tabOne())]),
                        Column(children: [Container(height: 6, color: tab2Color), Expanded(child: tabTwo())]),
                        Column(children: [Container(height: 6, color: tab3Color), Expanded(child: tabThree())]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  bottomTabFour(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
