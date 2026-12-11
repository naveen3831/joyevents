import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/app_theme.dart';
import '../../services/api_service.dart';

class CustomServiceRequestScreen extends StatefulWidget {
  const CustomServiceRequestScreen({super.key});

  @override
  State<CustomServiceRequestScreen> createState() =>
      _CustomServiceRequestScreenState();
}

class _CustomServiceRequestScreenState
    extends State<CustomServiceRequestScreen> {
  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController(text: '1');
  final _budgetCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _selectedCat = 'General / Other';
  DateTime? _selectedDate;
  bool _submitting = false;

  final List<String> _categories = const [
    'General / Other',
    'Decoration',
    'Catering',
    'Photography',
    'Music',
    'Logistics',
    'Beauty',
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _quantityCtrl.dispose();
    _budgetCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        fontSize: 13.5,
        color: AppTheme.subtitleColor.withValues(alpha: 0.7),
      ),
      filled: true,
      fillColor: const Color(0xFFF5F6FA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
      suffixIcon: suffixIcon,
    );
  }

  Widget _label(String text, {IconData? icon, bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: AppTheme.primaryColor),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          if (required)
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Colors.redAccent,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty ||
        _selectedDate == null ||
        _locationCtrl.text.trim().isEmpty ||
        _notesCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required (*) fields'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final budgetVal = double.tryParse(_budgetCtrl.text.trim());
      await ApiService().dio.post(
        '/api/custom-service-requests',
        data: {
          'serviceTitle': _titleCtrl.text.trim(),
          'category': _selectedCat,
          'eventDate': _selectedDate!.toIso8601String(),
          'location': _locationCtrl.text.trim(),
          'quantity': int.tryParse(_quantityCtrl.text.trim()) ?? 1,
          if (budgetVal != null) 'budget': budgetVal,
          'description': _notesCtrl.text.trim(),
        },
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Custom service request submitted!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Custom Service Request',
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppTheme.textColor,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Service Title', required: true),
              TextField(
                controller: _titleCtrl,
                decoration: _fieldDecoration(
                  hint: 'e.g., Drone Videography & Aerial Fireworks',
                ),
              ),
              const SizedBox(height: 14),
              _label('Category'),
              DropdownButtonFormField<String>(
                initialValue: _selectedCat,
                decoration: _fieldDecoration(hint: 'General / Other'),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCat = val);
                },
              ),
              const SizedBox(height: 14),
              _label('Event Date',
                  icon: Icons.calendar_today_outlined, required: true),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
                child: InputDecorator(
                  decoration: _fieldDecoration(
                    hint: 'dd-mm-yyyy',
                    suffixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: AppTheme.textColor,
                    ),
                  ),
                  child: Text(
                    _selectedDate == null
                        ? 'dd-mm-yyyy'
                        : '${_selectedDate!.day.toString().padLeft(2, '0')}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.year}',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      color: _selectedDate == null
                          ? AppTheme.subtitleColor.withValues(alpha: 0.7)
                          : AppTheme.textColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _label('Location / City',
                  icon: Icons.location_on_outlined, required: true),
              TextField(
                controller: _locationCtrl,
                decoration: _fieldDecoration(hint: 'e.g., Grand Hyatt, Mumbai'),
              ),
              const SizedBox(height: 14),
              _label('Quantity / Count', icon: Icons.groups_outlined),
              TextField(
                controller: _quantityCtrl,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(hint: '1'),
              ),
              const SizedBox(height: 14),
              _label('Budget in ₹ (Optional)', icon: Icons.currency_rupee),
              TextField(
                controller: _budgetCtrl,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(hint: 'e.g., 25000'),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _label('Detailed Requirements',
                      icon: Icons.description_outlined, required: true),
                  Text(
                    '${_notesCtrl.text.length}/1000',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: AppTheme.subtitleColor,
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _notesCtrl,
                maxLines: 4,
                maxLength: 1000,
                onChanged: (_) => setState(() {}),
                decoration: _fieldDecoration(
                  hint:
                      'Describe your special requirements, team size, duration, style, or specific equipment needed...',
                ).copyWith(counterText: ''),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Submit Request',
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
