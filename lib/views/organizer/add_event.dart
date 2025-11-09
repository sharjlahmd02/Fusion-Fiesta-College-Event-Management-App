import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';
import 'package:fusion_fiesta_app/services/event_service.dart';

const primaryPurple = Color(0xFF6A1B9A);

class AddEventPage extends StatefulWidget {
  const AddEventPage({super.key});

  @override
  State<AddEventPage> createState() => _AddEventPageState();
}

class _AddEventPageState extends State<AddEventPage> {
  final _formKey = GlobalKey<FormState>();
  final EventService _eventService = EventService();

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _participantLimitCtrl = TextEditingController();
  final _ticketPriceCtrl = TextEditingController();

  String? _selectedCategory;
  String? _selectedDepartment;
  DateTime? _startTime;
  DateTime? _endTime;

  Uint8List? _bannerBytes;
  String? _bannerName;
  bool _loading = false;

  final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');

  Future<void> _pickBanner() async {
    final picker = ImagePicker();
    try {
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _bannerBytes = bytes;
          _bannerName = picked.name;
        });
      }
    } catch (e) {
      debugPrint("Image pick failed: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to pick image: $e")));
      }
    }
  }

  Future<void> _pickDateTime(bool isStart) async {
    DateTime now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(2100),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() => isStart ? _startTime = selected : _endTime = selected);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select start & end time")),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final event = Event(
        id: '',
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        category: _selectedCategory ?? "General",
        department: _selectedDepartment ?? "All",
        startTime: _startTime!,
        endTime: _endTime!,
        venue: _locationCtrl.text.trim(),
        bannerUrl: null,
        status: "pending",
        createdBy: "",
        createdAt: null,
        registeredCount: 0,
        participantLimit: int.parse(_participantLimitCtrl.text.trim()),
        ticketPrice: double.tryParse(_ticketPriceCtrl.text.trim()) ?? 0,
      );

      await _eventService.createEvent(
        event: event,
        bannerBytes: _bannerBytes,
        bannerName: _bannerName,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Event submitted for approval")),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _participantLimitCtrl.dispose();
    _ticketPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: primaryPurple,
        title: const Text(
          "Create Event",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),

        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _pickBanner,
                        child: Container(
                          height: 180,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade600),
                          ),
                          child:
                              _bannerBytes == null
                                  ? const Center(
                                    child: Icon(
                                      Icons.add_a_photo,
                                      size: 50,
                                      color: Colors.grey,
                                    ),
                                  )
                                  : ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.memory(
                                      _bannerBytes!,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(_titleCtrl, "Event Title", Icons.title),
                      const SizedBox(height: 16),
                      _buildTextField(
                        _descCtrl,
                        "Description",
                        Icons.description,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown(
                        value: _selectedCategory,
                        label: "Category",
                        icon: Icons.category,
                        items: ["Technical", "Cultural", "Sports", "General"],
                        onChanged: (v) => setState(() => _selectedCategory = v),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown(
                        value: _selectedDepartment,
                        label: "Department",
                        icon: Icons.apartment,
                        items: ["CSE", "ECE", "MECH", "CIVIL", "All"],
                        onChanged:
                            (v) => setState(() => _selectedDepartment = v),
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        _locationCtrl,
                        "Location",
                        Icons.location_on,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTimeCard(
                              label: "Start Time",
                              dateTime: _startTime,
                              icon: Icons.access_time,
                              onTap: () => _pickDateTime(true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildTimeCard(
                              label: "End Time",
                              dateTime: _endTime,
                              icon: Icons.access_time_filled,
                              onTap: () => _pickDateTime(false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        _participantLimitCtrl,
                        "Participant Limit",
                        Icons.group,
                        type: TextInputType.number,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        _ticketPriceCtrl,
                        "Ticket Price",
                        Icons.attach_money,
                        type: TextInputType.number,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryPurple,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _submit,
                        icon: const Icon(Icons.save, color: Colors.white),
                        label: const Text(
                          "Submit Event",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildTextField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType type = TextInputType.text,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: type,
      validator: (v) => v == null || v.isEmpty ? "Enter $label" : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required String label,
    required IconData icon,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      items:
          items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildTimeCard({
    required String label,
    required DateTime? dateTime,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade600),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey.shade100,
        ),
        child: Row(
          children: [
            Icon(icon, color: primaryPurple),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                dateTime == null
                    ? "Select $label"
                    : dateFormat.format(dateTime),
                style: TextStyle(
                  color: dateTime == null ? Colors.black : Colors.black87,
                  fontWeight:
                      dateTime == null ? FontWeight.normal : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
