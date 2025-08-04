import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lect2/newuxui/DBpath.dart';
import 'package:flutter_lect2/newuxui/page/login/login_screen.dart';
import 'package:flutter_lect2/newuxui/page/salepage/Salepage.dart';
import 'package:flutter_lect2/newuxui/page/work_shift/start_shift_page.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ShiftGatePage extends StatefulWidget {
  const ShiftGatePage({Key? key}) : super(key: key);

  @override
  State<ShiftGatePage> createState() => _ShiftGatePageState();
}

class _ShiftGatePageState extends State<ShiftGatePage> {
  @override
  void initState() {
    super.initState();
    // ใช้ WidgetsBinding เพื่อให้แน่ใจว่า context พร้อมใช้งานก่อนเรียก Navigator
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndNavigate();
    });
  }

  Future<void> _checkAndNavigate() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('user_data');

    if (userDataString == null) {
      // ไม่มีข้อมูลผู้ใช้, กลับไปหน้า Login
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
      return;
    }

    final userData = json.decode(userDataString);
    final employeeId = userData['UID'];

    try {
      final response = await http.get(
        Uri.parse("${basePath().bpath()}/main/shift/status/$employeeId"),
      );

      if (!mounted) return; // ตรวจสอบว่า widget ยังอยู่ใน tree

      if (response.statusCode == 200) {
        final shiftStatusData = json.decode(response.body);
        if (shiftStatusData['isOpen'] == true) {
          // กะเปิดอยู่แล้ว -> ไปหน้าขาย
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const SalePage()),
          );
        } else {
          // ยังไม่เปิดกะ -> ไปหน้าเปิดกะ
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const StartShiftPage()),
          );
        }
      } else {
        // หาก API มีปัญหา, ไปหน้าเปิดกะเผื่อไว้ก่อน
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const StartShiftPage()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Error checking shift status: $e"),
        backgroundColor: Colors.red,
      ));
      // ดีดกลับไปหน้า Login หากมีปัญหาการเชื่อมต่อ
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // หน้านี้จะแสดงแค่ Loading ขณะที่กำลังตรวจสอบข้อมูล
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFFE45C58)),
            SizedBox(height: 20),
            Text("ກຳລັງກວດສອບສະຖານະກະ...", style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
