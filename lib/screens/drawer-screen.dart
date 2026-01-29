import 'package:car_controller/screens/heat-maps.dart';
import 'package:car_controller/screens/notification.dart';
import 'package:car_controller/screens/setting-screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../auth/authgate.dart';
import 'dashboard.dart';
import 'homescreen.dart';

class DrawerScreen extends StatelessWidget {
  const DrawerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10),
        color: Colors.green.shade50,
        width: 250,
        child: Column(
          children: [
            Image.asset("images/logo.png", height: 150,),
            Divider(height: 20, color: Color(0xFF123500), thickness: 2,),
            Container(
              decoration: BoxDecoration(
                color: Colors.green.shade900,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                leading: Icon(Icons.dashboard_customize, color: Colors.green.shade50,),
                title: Text("Dashboard", style: TextStyle(color: Colors.white),),
                onTap: ()=> Navigator.push(context, MaterialPageRoute(builder: (context)=>CarDashboardScreen())),
              ),
            ),
            SizedBox(height: 10,),
            Container(
              decoration: BoxDecoration(
                color: Colors.green.shade900,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                leading: Icon(Icons.control_camera, color: Colors.green.shade50,),
                title: Text("Controls", style: TextStyle(color: Colors.white),),
                onTap: ()=> Navigator.push(context, MaterialPageRoute(builder: (context)=>HomeScreen())),
              ),
            ),
            // SizedBox(height: 10,),
            // Container(
            //   decoration: BoxDecoration(
            //     color: Colors.green.shade900,
            //     borderRadius: BorderRadius.circular(10),
            //   ),
            //   child: ListTile(
            //     leading: Icon(Icons.map_sharp, color: Colors.green.shade50,),
            //     title: Text("Waypoints", style: TextStyle(color: Colors.white),),
            //     onTap: ()=> Navigator.push(context, MaterialPageRoute(builder: (context)=>PathScreen())),
            //   ),
            // ),
            SizedBox(height: 10,),
            Container(
              decoration: BoxDecoration(
                color: Colors.green.shade900,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                leading: Icon(Icons.notifications, color: Colors.green.shade50,),
                title: Text("Notifications", style: TextStyle(color: Colors.white),),
                onTap: ()=> Navigator.push(context, MaterialPageRoute(builder: (context)=>NotificationsScreen())),
              ),
            ),
            SizedBox(height: 10,),
            Container(
              decoration: BoxDecoration(
                color: Colors.green.shade900,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                leading: Icon(Icons.settings, color: Colors.green.shade50,),
                title: Text("Settings", style: TextStyle(color: Colors.white),),
                onTap: ()=> Navigator.push(context, MaterialPageRoute(builder: (context)=>SettingsScreen())),
              ),
            ),
            Spacer(),
            Container(
              decoration: BoxDecoration(
                color: Colors.green.shade900,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                leading: Icon(Icons.logout, color: Colors.green.shade50,),
                title: Text("Logout", style: TextStyle(color: Colors.white),),
                onTap: () async{
                  await FirebaseAuth.instance.signOut();
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context)=>AuthGate()));
                },
              ),
            ),
            SizedBox(height: 10,),
          ],
        ),
      ),
    );
  }
}
