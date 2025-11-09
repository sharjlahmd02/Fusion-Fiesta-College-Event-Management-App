import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';
import 'package:fusion_fiesta_app/services/event_service.dart';

class EditEventPage extends StatefulWidget {
  final Event event;
  const EditEventPage({super.key, required this.event});

  @override
  State<EditEventPage> createState() => _EditEventPageState();
}

class _EditEventPageState extends State<EditEventPage> {
  final _formKey = GlobalKey<FormState>();
  final EventService _eventService = EventService();

  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _participantLimitCtrl;
  late TextEditingController _ticketPriceCtrl;

  String? _selectedCategory;
  String? _selectedDepartment;
  DateTime? _startTime;
  DateTime? _endTime;

  Uint8List? _bannerBytes;
  String? _bannerName;
  bool _loading = false;

  final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _titleCtrl = TextEditingController(text: e.title);
    _descCtrl = TextEditingController(text: e.description);
    _locationCtrl = TextEditingController(text: e.venue);
    _participantLimitCtrl = TextEditingController(
      text: (e.participantLimit ?? 0).toString(),
    );
    _ticketPriceCtrl = TextEditingController(
      text: (e.ticketPrice ?? 0).toString(),
    );
    _selectedCategory = e.category;
    _selectedDepartment = e.department;
    _startTime = e.startTime;
    _endTime = e.endTime;
  }

  Future<void> _pickBanner() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _bannerBytes = bytes;
        _bannerName = picked.name;
      });
    }
  }

  Future<void> _pickDateTime(bool isStart) async {
    DateTime now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: isStart ? (_startTime ?? now) : (_endTime ?? now),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        isStart ? (_startTime ?? now) : (_endTime ?? now),
      ),
    );
    if (time == null) return;
    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (isStart) {
        _startTime = selected;
      } else {
        _endTime = selected;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Please select start & end time"),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final updated = Event(
        id: widget.event.id,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        category: _selectedCategory ?? widget.event.category,
        department: _selectedDepartment ?? widget.event.department,
        startTime: _startTime!,
        endTime: _endTime!,
        venue: _locationCtrl.text.trim(),
        bannerUrl: widget.event.bannerUrl,
        status: widget.event.status,
        createdBy: widget.event.createdBy,
        createdAt: widget.event.createdAt,
        registeredCount: widget.event.registeredCount ?? 0,
        participantLimit:
            int.tryParse(_participantLimitCtrl.text.trim()) ??
            (widget.event.participantLimit ?? 0),
        ticketPrice:
            double.tryParse(_ticketPriceCtrl.text.trim()) ??
            (widget.event.ticketPrice ?? 0),
      );
      await _eventService.updateEvent(
        event: updated,
        bannerBytes: _bannerBytes,
        bannerName: _bannerName,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Event updated successfully"),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: Colors.red,
        ),
      );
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

  Widget _buildTimeCard({
    required String label,
    required DateTime? dateTime,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Color(0xFF6A1B9A).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Color(0xFF6A1B9A), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateTime == null
                          ? "Select $label"
                          : dateFormat.format(dateTime),
                      style: TextStyle(
                        color:
                            dateTime == null
                                ? Colors.grey[500]
                                : Colors.black87,
                        fontWeight:
                            dateTime == null
                                ? FontWeight.normal
                                : FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_drop_down_rounded,
                color: Colors.grey[400],
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey[600]),
          prefixIcon: Container(
            margin: const EdgeInsets.only(left: 8, right: 8),
            child: Icon(icon, color: Color(0xFF6A1B9A), size: 20),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 16,
          ),
        ),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(color: Colors.grey[600]),
            prefixIcon: Container(
              margin: const EdgeInsets.only(left: 8, right: 8),
              child: Icon(icon, color: Color(0xFF6A1B9A), size: 20),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 16,
            ),
          ),
          items:
              items
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(
                        e,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color:
                              Colors.black87, // Changed text color to black87
                        ),
                      ),
                    ),
                  )
                  .toList(),
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87, // Changed text color to black87
          ),
          dropdownColor: Colors.white,
          icon: Icon(Icons.arrow_drop_down_rounded, color: Colors.grey[400]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Edit Event",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body:
          _loading
              ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      "Updating Event...",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Banner Section
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Event Banner",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Tap to change the banner image",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: _pickBanner,
                            child: Container(
                              height: 180,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                  width: 2,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child:
                                    _bannerBytes == null
                                        ? (widget.event.bannerUrl != null &&
                                                widget
                                                    .event
                                                    .bannerUrl!
                                                    .isNotEmpty
                                            ? Image.network(
                                              widget.event.bannerUrl!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (
                                                context,
                                                error,
                                                stackTrace,
                                              ) {
                                                return _buildPlaceholderBanner();
                                              },
                                            )
                                            : _buildPlaceholderBanner())
                                        : Image.memory(
                                          _bannerBytes!,
                                          fit: BoxFit.cover,
                                        ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Basic Information Section
                      const Text(
                        "Basic Information",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),

                      _buildFormField(
                        controller: _titleCtrl,
                        label: "Event Title",
                        icon: Icons.title_rounded,
                        validator:
                            (v) =>
                                v == null || v.isEmpty ? "Enter title" : null,
                      ),

                      const SizedBox(height: 16),

                      _buildFormField(
                        controller: _descCtrl,
                        label: "Description",
                        icon: Icons.description_rounded,
                        maxLines: 3,
                        validator:
                            (v) =>
                                v == null || v.isEmpty
                                    ? "Enter description"
                                    : null,
                      ),

                      const SizedBox(height: 16),

                      // Category and Department Row
                      Row(
                        children: [
                          Expanded(
                            child: _buildDropdownField(
                              label: "Category",
                              icon: Icons.category_rounded,
                              value: _selectedCategory,
                              items: const [
                                "Technical",
                                "Cultural",
                                "Sports",
                                "General",
                              ],
                              onChanged:
                                  (v) => setState(() => _selectedCategory = v),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: _buildDropdownField(
                              label: "Department",
                              icon: Icons.apartment_rounded,
                              value: _selectedDepartment,
                              items: const [
                                "CSE",
                                "ECE",
                                "MECH",
                                "CIVIL",
                                "All",
                              ],
                              onChanged:
                                  (v) =>
                                      setState(() => _selectedDepartment = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _buildFormField(
                        controller: _locationCtrl,
                        label: "Venue Location",
                        icon: Icons.location_on_rounded,
                        validator:
                            (v) =>
                                v == null || v.isEmpty ? "Enter venue" : null,
                      ),

                      const SizedBox(height: 24),

                      // Date & Time Section
                      const Text(
                        "Date & Time",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),

                      _buildTimeCard(
                        label: "Start Time",
                        dateTime: _startTime,
                        icon: Icons.access_time_rounded,
                        onTap: () => _pickDateTime(true),
                      ),

                      const SizedBox(height: 12),

                      _buildTimeCard(
                        label: "End Time",
                        dateTime: _endTime,
                        icon: Icons.access_time_filled_rounded,
                        onTap: () => _pickDateTime(false),
                      ),

                      const SizedBox(height: 24),

                      // Event Details Section
                      const Text(
                        "Event Details",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: _buildFormField(
                              controller: _participantLimitCtrl,
                              label: "Participant Limit",
                              icon: Icons.people_rounded,
                              keyboardType: TextInputType.number,
                              validator:
                                  (v) =>
                                      v == null || v.isEmpty
                                          ? "Enter limit"
                                          : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildFormField(
                              controller: _ticketPriceCtrl,
                              label: "Ticket Price (₹)",
                              icon: Icons.attach_money_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          "Set ticket price to 0 for free events",
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Update Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF6A1B9A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 2,
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.save_rounded, size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Update Event",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildPlaceholderBanner() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_a_photo_rounded, size: 48, color: Colors.grey),
          SizedBox(height: 8),
          Text(
            "Add Banner Image",
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
