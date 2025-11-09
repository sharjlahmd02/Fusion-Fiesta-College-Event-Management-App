import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/auth/login.dart';
import 'package:fusion_fiesta_app/services/auth_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  String selectedRole = "Student";
  final _authService = AuthService();
  final _formKey = GlobalKey<FormState>();

  final fullNameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();
  final studentIdCtrl = TextEditingController();
  final designationCtrl = TextEditingController();

  // Dropdown values
  String? selectedDepartment;
  String? selectedSemester;

  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Dropdown options
  final List<String> departments = [
    'CSE',
    'IT',
    'Civil',
    'English',
    'Commerce',
    'AI',
  ];

  final List<String> semesters = [
    'Semester 1',
    'Semester 2',
    'Semester 3',
    'Semester 4',
    'Semester 5',
    'Semester 6',
    'Semester 7',
    'Semester 8',
  ];

  @override
  void dispose() {
    fullNameCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();
    confirmPasswordCtrl.dispose();
    studentIdCtrl.dispose();
    designationCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await _authService.createAccount(
        fullName: fullNameCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        password: passwordCtrl.text.trim(),
        confirmPassword: confirmPasswordCtrl.text.trim(),
        role: selectedRole,
        department: selectedRole == "Student" ? selectedDepartment : null,
        studentId: selectedRole == "Student" ? studentIdCtrl.text.trim() : null,
        yearOrSemester: selectedRole == "Student" ? selectedSemester : null,
        designation:
            selectedRole == "Organizer" ? designationCtrl.text.trim() : null,
      );

      if (!mounted) return;

      // Use showMessage instead of SnackBar
      showMessage(
        "Account created successfully! Please verify your email before logging in.",
        context,
        isError: false,
      );

      gotoPage(const LoginPage(), context);
    } catch (e) {
      // Use showMessage for errors as well
      showMessage("Error: $e", context, isError: true);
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
                padding: const EdgeInsets.all(20),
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
                      const Text(
                        "Create Account",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF6A1B9A),
                        ),
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        decoration: _inputDecoration(
                          "Select Role",
                          Icons.group,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: "Student",
                            child: Text("Student"),
                          ),
                          DropdownMenuItem(
                            value: "Organizer",
                            child: Text("Organizer"),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            selectedRole = value!;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      if (selectedRole == "Student") ...[
                        _buildTextField(
                          "Full Name",
                          Icons.person,
                          fullNameCtrl,
                          validator:
                              (v) => v!.isEmpty ? "Enter full name" : null,
                        ),
                        _gap(),
                        _buildTextField(
                          "Email",
                          Icons.email,
                          emailCtrl,
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Enter email";
                            if (!RegExp(
                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                            ).hasMatch(v)) {
                              return "Enter valid email";
                            }
                            return null;
                          },
                        ),
                        _gap(),
                        _buildDepartmentDropdown(),
                        _gap(),
                        _buildTextField(
                          "Student ID",
                          Icons.badge,
                          studentIdCtrl,
                          validator:
                              (v) => v!.isEmpty ? "Enter student ID" : null,
                        ),
                        _gap(),
                        _buildSemesterDropdown(),
                        _gap(),
                        _buildPasswordField(
                          "Password",
                          Icons.lock,
                          passwordCtrl,
                          obscure: _obscurePassword,
                          toggle:
                              () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Enter password";
                            if (v.length < 6)
                              return "Password must be at least 6 characters";
                            return null;
                          },
                        ),
                        _gap(),
                        _buildPasswordField(
                          "Confirm Password",
                          Icons.lock_outline,
                          confirmPasswordCtrl,
                          obscure: _obscureConfirmPassword,
                          toggle:
                              () => setState(
                                () =>
                                    _obscureConfirmPassword =
                                        !_obscureConfirmPassword,
                              ),
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return "Confirm your password";
                            if (v != passwordCtrl.text)
                              return "Passwords do not match";
                            return null;
                          },
                        ),
                      ],

                      if (selectedRole == "Organizer") ...[
                        _buildTextField(
                          "Full Name",
                          Icons.person,
                          fullNameCtrl,
                          validator:
                              (v) => v!.isEmpty ? "Enter full name" : null,
                        ),
                        _gap(),
                        _buildTextField(
                          "Email",
                          Icons.email,
                          emailCtrl,
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Enter email";
                            if (!RegExp(
                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                            ).hasMatch(v)) {
                              return "Enter valid email";
                            }
                            return null;
                          },
                        ),
                        _gap(),
                        _buildTextField(
                          "Designation",
                          Icons.work,
                          designationCtrl,
                          validator:
                              (v) => v!.isEmpty ? "Enter designation" : null,
                        ),
                        _gap(),
                        _buildPasswordField(
                          "Password",
                          Icons.lock,
                          passwordCtrl,
                          obscure: _obscurePassword,
                          toggle:
                              () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Enter password";
                            if (v.length < 6)
                              return "Password must be at least 6 characters";
                            return null;
                          },
                        ),
                        _gap(),
                        _buildPasswordField(
                          "Confirm Password",
                          Icons.lock_outline,
                          confirmPasswordCtrl,
                          obscure: _obscureConfirmPassword,
                          toggle:
                              () => setState(
                                () =>
                                    _obscureConfirmPassword =
                                        !_obscureConfirmPassword,
                              ),
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return "Confirm your password";
                            if (v != passwordCtrl.text)
                              return "Passwords do not match";
                            return null;
                          },
                        ),
                      ],

                      const SizedBox(height: 24),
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
                        onPressed: _loading ? null : _register,
                        child:
                            _loading
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : const Text(
                                  "Register",
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Already have an account?"),
                          TextButton(
                            onPressed: () {
                              gotoPage(const LoginPage(), context);
                            },
                            child: const Text(
                              "Log In",
                              style: TextStyle(
                                color: Color(0xFF6A1B9A),
                                fontWeight: FontWeight.bold,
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

  Widget _gap() => const SizedBox(height: 16);

  Widget _buildTextField(
    String label,
    IconData icon,
    TextEditingController controller, {
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: _inputDecoration(label, icon),
      validator: validator,
    );
  }

  Widget _buildDepartmentDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedDepartment,
      decoration: _inputDecoration("Select Department", Icons.account_tree),
      items:
          departments.map((String department) {
            return DropdownMenuItem<String>(
              value: department,
              child: Text(department),
            );
          }).toList(),
      onChanged: (String? value) {
        setState(() {
          selectedDepartment = value;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select department';
        }
        return null;
      },
    );
  }

  Widget _buildSemesterDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedSemester,
      decoration: _inputDecoration("Select Semester", Icons.school),
      items:
          semesters.map((String semester) {
            return DropdownMenuItem<String>(
              value: semester,
              child: Text(semester),
            );
          }).toList(),
      onChanged: (String? value) {
        setState(() {
          selectedSemester = value;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select semester';
        }
        return null;
      },
    );
  }

  Widget _buildPasswordField(
    String label,
    IconData icon,
    TextEditingController controller, {
    required bool obscure,
    required VoidCallback toggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      decoration: _inputDecoration(label, icon).copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off : Icons.visibility,
            color: Color(0xFF6A1B9A),
          ),
          onPressed: toggle,
        ),
      ),
      validator: validator,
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
