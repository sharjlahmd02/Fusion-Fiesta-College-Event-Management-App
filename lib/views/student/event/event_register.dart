import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';
import 'package:fusion_fiesta_app/services/event_registeration_sevice.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/student/shortcuts/my_events.dart';
import 'package:fusion_fiesta_app/views/student/std_dashboard.dart';

const primaryPurple = Color(0xFF6A1B9A);

class EventRegisterPage extends StatefulWidget {
  final Event event;
  const EventRegisterPage({super.key, required this.event});

  @override
  State<EventRegisterPage> createState() => _EventRegisterPageState();
}

class _EventRegisterPageState extends State<EventRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final EventRegistrationService _registrationService = EventRegistrationService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _currentUserName;

  String? _name;
  String? _phone;
  String? _cardNumber;
  String? _expiryDate;
  String? _cvv;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        setState(() {
          _currentUserName = userDoc.data()?['fullName'];
          _name = _currentUserName;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Color(0xFF6A1B9A),
        elevation: 0,
        title: const Text(
          "Event Registration",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Event Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color.fromARGB(255, 105, 27, 154),
                      const Color.fromARGB(153, 105, 27, 154)
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF6A1B9A).withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: primaryPurple.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.event,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.event.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildInfoRow(Icons.location_on, widget.event.venue),
                    const SizedBox(height: 8),
                    _buildInfoRow(Icons.people, "Limit: ${widget.event.participantLimit}" ),
                    const SizedBox(height: 8),
                    _buildInfoRow(
                      Icons.attach_money,
                      widget.event.ticketPrice == 0
                          ? "Free Event"
                          : "Rs. ${widget.event.ticketPrice.toStringAsFixed(0)}",
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Personal Information Section
              _buildSectionHeader("Personal Information"),
              const SizedBox(height: 16),
              
              TextFormField(
                decoration: _buildInputDecoration(
                  label: "Full Name",
                  icon: Icons.person_outline,
                ),
                initialValue: _currentUserName,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return "Please enter your full name";
                  }
                  if (val.trim().length < 2) {
                    return "Name must be at least 2 characters";
                  }
                  return null;
                },
                onSaved: (val) => _name = val?.trim(),
              ),
              
              const SizedBox(height: 20),
              
              TextFormField(
                decoration: _buildInputDecoration(
                  label: "Phone Number",
                  icon: Icons.phone_iphone_outlined,
                ),
                keyboardType: TextInputType.phone,
                validator: (val) {
                  if (val == null || val.isEmpty) {
                    return "Please enter your phone number";
                  }
                  final cleaned = val.replaceAll(RegExp(r'[^\d]'), '');
                  if (cleaned.length < 10) {
                    return "Enter a valid 10-digit phone number";
                  }
                  return null;
                },
                onSaved: (val) => _phone = val?.trim(),
              ),
              
              // Payment Section (only for paid events)
              if (widget.event.ticketPrice > 0) ...[
                const SizedBox(height: 32),
                _buildSectionHeader("Payment Details"),
                const SizedBox(height: 16),
                
                TextFormField(
                  decoration: _buildInputDecoration(
                    label: "Card Number",
                    icon: Icons.credit_card_outlined,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return "Please enter card number";
                    }
                    final cleaned = val.replaceAll(RegExp(r'[^\d]'), '');
                    if (cleaned.length != 16) {
                      return "Card number must be 16 digits";
                    }
                    if (!RegExp(r'^[0-9]{16}$').hasMatch(cleaned)) {
                      return "Enter a valid card number";
                    }
                    return null;
                  },
                  onSaved: (val) => _cardNumber = val?.trim(),
                ),
                
                const SizedBox(height: 20),
                
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        decoration: _buildInputDecoration(
                          label: "(MM/YY)",
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return "Please enter expiry date";
                          }
                          if (!RegExp(r'^(0[1-9]|1[0-2])\/([0-9]{2})$').hasMatch(val)) {
                            return "Enter valid MM/YY format";
                          }
                          
                          // Additional expiry date validation
                          final parts = val.split('/');
                          final month = int.tryParse(parts[0]);
                          final year = int.tryParse(parts[1]);
                          
                          if (month == null || year == null) {
                            return "Invalid date";
                          }
                          
                          final now = DateTime.now();
                          final currentYear = now.year % 100;
                          final currentMonth = now.month;
                          
                          if (year < currentYear || (year == currentYear && month < currentMonth)) {
                            return "Card has expired";
                          }
                          
                          return null;
                        },
                        onSaved: (val) => _expiryDate = val?.trim(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        decoration: _buildInputDecoration(
                          label: "CVV",
                        ),
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return "Please enter CVV";
                          }
                          if (val.length != 3 || !RegExp(r'^[0-9]{3}$').hasMatch(val)) {
                            return "CVV must be 3 digits";
                          }
                          return null;
                        },
                        onSaved: (val) => _cvv = val?.trim(),
                      ),
                    ),
                  ],
                ),
              ],
              
              const SizedBox(height: 40),
              
              // Register Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryPurple,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: primaryPurple.withOpacity(0.3),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isLoading ? null : _handleRegister,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_outline, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              "Register Now",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Security Note for paid events
              if (widget.event.ticketPrice > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.security, color: Colors.green.shade600, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Your payment details are secure and encrypted",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: primaryPurple,
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: Colors.white,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
            color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade600),
      prefixIcon: icon != null
          ? Icon(icon, color: primaryPurple.withOpacity(0.7))
          : null,
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade600, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();
    setState(() => _isLoading = true);

    try {
      await _registrationService.registerForEvent(
        widget.event.id,
        name: _name!,
        phone: _phone!,
      );

      if (widget.event.ticketPrice > 0) {
        await Future.delayed(const Duration(seconds: 2));
      }

      if (!mounted) return;


      setState(() => _isLoading = false);
      // Show success dialog
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          icon: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle, color: Colors.green, size: 40),
          ),
          title: const Text(
            "Registration Successful!",
            style: TextStyle(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          content: Text(
            "You have successfully registered for ${widget.event.title}",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryPurple,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  gotoAndRemoveAll(StdDashboard(), context); 
                },
                child: const Text("Go to Home"),
              ),
            ),
          ],
        ),
      );

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Registration failed: ${e.toString()}"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}