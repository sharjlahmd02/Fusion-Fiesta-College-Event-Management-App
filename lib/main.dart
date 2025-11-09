import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/firebase_options.dart';
import 'package:fusion_fiesta_app/utils/splash_scren.dart';
import 'package:fusion_fiesta_app/views/admin/admin_dashboard.dart';
import 'package:fusion_fiesta_app/views/auth/auth_gate.dart';
import 'package:fusion_fiesta_app/views/auth/starter.dart';
import 'package:fusion_fiesta_app/views/organizer/org_dashboard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  await dotenv.load(fileName: ".env");

//supabase
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  //firebase
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, home: SplashScreen());
  }
}
