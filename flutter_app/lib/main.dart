import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api_service.dart';
import 'providers/theme_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/user_dashboard.dart';
import 'screens/chatbot_placeholder.dart';
import 'screens/complaint/new_complaint.dart';
import 'screens/complaint/track_complaint.dart';
import 'screens/staff/staff_dashboard.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/settings/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiService();
  runApp(MyApp(api: api));
}

class MyApp extends StatelessWidget {
  final ApiService api;
  const MyApp({Key? key, required this.api}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        Provider<ApiService>.value(value: api),
      ],
      child: Consumer<ThemeProvider>(builder: (context, theme, _) {
        return MaterialApp(
          title: 'RailAid',
          theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
          darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
          themeMode: theme.mode,
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/login': (context) => const LoginScreen(),
            '/register': (context) => const RegisterScreen(),
            '/user': (context) => const UserDashboard(),
            '/complaint/new': (context) => const NewComplaintScreen(),
            '/complaint/track': (context) => const TrackComplaintScreen(),
            '/chatbot': (context) => const ChatbotPlaceholder(),
            '/admin': (context) => const AdminDashboard(),
            '/settings': (context) => const SettingsScreen(),
          },
          onGenerateRoute: (settings) {
            if (settings.name != null && settings.name!.startsWith('/staff/')) {
              final dept = settings.name!.split('/').last;
              return MaterialPageRoute(builder: (_) => StaffDashboard(department: dept));
            }
            return null;
          },
        );
      }),
    );
  }
}
