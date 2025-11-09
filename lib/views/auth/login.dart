import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/services/auth_service.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/admin/admin_dashboard.dart';
import 'package:fusion_fiesta_app/views/auth/forget.dart';
import 'package:fusion_fiesta_app/views/auth/register.dart';
import 'package:fusion_fiesta_app/views/organizer/org_dashboard.dart';
import 'package:fusion_fiesta_app/views/student/std_dashboard.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final AuthService _authService = AuthService();

  bool _loading = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final email = emailCtrl.text.trim();
      final password = passCtrl.text.trim();

      if (email == "admin@firebase.com" && password == "admin@firebase") {
        gotoAndRemoveAll(const AdminDashboardView(), context);
        return;
      }

      await _authService.login(email, password);

      final userData = await _authService.getUserDetails();
      final role = (userData?['role'] ?? '') as String;

      if (role == "Student") {
        gotoAndRemoveAll(const StdDashboard(), context);
      } else if (role == "Organizer") {
        gotoAndRemoveAll(const OrgDashboard(), context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Unknown role. Contact admin.")),
        );
      }
    } catch (e) {
      String errorMessage;

      // Convert the error to string for pattern matching
      final errorString = e.toString();

      // Handle specific error cases
      if (errorString.contains('invalid-credential') ||
          errorString.contains('wrong-password') ||
          errorString.contains('user-not-found') ||
          errorString.contains('INVALID_LOGIN_CREDENTIALS')) {
        errorMessage =
            "Invalid credentials. Please check your email and password.";
      } else if (errorString.contains('network-request-failed') ||
          errorString.contains('socket') ||
          errorString.contains('internet') ||
          errorString.contains('connection') ||
          errorString.contains('Network Error') ||
          errorString.contains('timeout')) {
        errorMessage =
            "No internet connection. Please check your network and try again.";
      } else if (errorString.contains('too-many-requests')) {
        errorMessage = "Too many login attempts. Please try again later.";
      } else if (errorString.contains('user-disabled')) {
        errorMessage =
            "This account has been disabled. Please contact support.";
      } else {
        errorMessage = "Login failed. Please try again.";
        // For debugging, you can print the actual error
        print("Login error: $e");
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -80,
            left: -60,
            child: _circleBlob(180, Color.fromARGB(44, 105, 27, 154)),
          ),
          Positioned(
            top: -40,
            right: -50,
            child: _circleBlob(140, Color.fromARGB(83, 105, 27, 154)),
          ),
          Positioned(
            bottom: -60,
            left: -50,
            child: _circleBlob(120, Color.fromARGB(44, 105, 27, 154)),
          ),
          Positioned(
            bottom: 40,
            right: 30,
            child: _circleBlob(70, Color.fromARGB(83, 105, 27, 154)),
          ),
          Center(
            child: SingleChildScrollView(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo Section
                      Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            // decoration: BoxDecoration(
                            //   color: Color(0xFF6A1B9A).withOpacity(0.1),
                            //   borderRadius: BorderRadius.circular(20),
                            //   border: Border.all(
                            //     color: Color(0xFF6A1B9A).withOpacity(0.2),
                            //     width: 2,
                            //   ),
                            // ),
                            child: Center(
                              child: Image.asset(
                                'assets/images/ff-logo-dark.png', 
                                width: 70,
                                height: 70,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  // Fallback icon if image is not found
                                  return Icon(
                                    Icons.event_rounded,
                                    size: 40,
                                    color: Color(0xFF6A1B9A),
                                  );
                                },
                              ),
                            ),
                          ),
                       
                       
                          // const SizedBox(height: 5),
                          // const Text(
                          //   "Fusion Fiesta",
                          //   style: TextStyle(
                          //     fontSize: 24,
                          //     fontWeight: FontWeight.w700,
                          //     fontFamily: "Montserrat",
                          //     color: Color(0xFF6A1B9A),
                          //     letterSpacing: 0.5,
                          //   ),
                          // ),
                         
                         
                          const SizedBox(height: 8),
                          const Text(
                            "Here We Go.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                              fontFamily: "Montserrat",
                              color: Colors.black87,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      TextFormField(
                        controller: emailCtrl,
                        decoration: _inputDecoration("Email", Icons.email),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Please enter your email";
                          }
                          if (!RegExp(
                            r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                          ).hasMatch(value)) {
                            return "Enter a valid email";
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: passCtrl,
                        obscureText: _obscurePassword,
                        decoration: _inputDecoration(
                          "Password",
                          Icons.lock,
                        ).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Color(0xFF6A1B9A),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Please enter your password";
                          }
                          if (value.length < 6) {
                            return "Password must be at least 6 characters";
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Color(0xFF6A1B9A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 3,
                          shadowColor: Color(0xFF6A1B9A).withOpacity(0.4),
                        ),
                        onPressed: _loading ? null : _login,
                        child:
                            _loading
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : const Text(
                                  "Log In",
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: "Montserrat",
                                  ),
                                ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          gotoPage(const ForgetPassPage(), context);
                        },
                        child: const Text(
                          "Forgot password?",
                          style: TextStyle(
                            color: Color(0xFF6A1B9A),
                            fontFamily: "Montserrat",
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "Don't have an account?",
                            style: TextStyle(fontFamily: "Montserrat"),
                          ),
                          TextButton(
                            onPressed: () {
                              gotoPage(const RegisterPage(), context);
                            },
                            child: const Text(
                              "Sign up",
                              style: TextStyle(
                                color: Color(0xFF6A1B9A),
                                fontWeight: FontWeight.bold,
                                fontFamily: "Montserrat",
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      hintText: label,
      prefixIcon: Icon(icon, color: Color(0xFF6A1B9A)),
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: const BorderSide(color: Colors.transparent, width: 0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: const BorderSide(color: Colors.transparent, width: 0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: const BorderSide(color: Color(0xFF6A1B9A), width: 1.5),
      ),
    );
  }

  Widget _circleBlob(double size, Color color) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}