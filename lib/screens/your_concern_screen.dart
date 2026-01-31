import 'package:callone/app_styles/app_colors.dart';
import 'package:callone/providers/appointment_provider.dart';
import 'package:callone/data/models/concern.dart';
import 'package:callone/providers/concern_provider.dart' hide Concern;
import 'package:callone/providers/selected_doctor_provider.dart';
import 'package:callone/widgets/hero_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class YourConcernScreen extends ConsumerStatefulWidget {
  const YourConcernScreen({super.key});

  @override
  ConsumerState<YourConcernScreen> createState() => _YourConcernScreenState();
}

class _YourConcernScreenState extends ConsumerState<YourConcernScreen> {
  double _severity = 1.0;
  final TextEditingController _durationController = TextEditingController(text: '10');
  String _durationUnit = 'Days';

  @override
  Widget build(BuildContext context) {
    final appColors = ref.watch(appColorsProvider);
    final doctor = ref.watch(selectedDoctorProvider);
    final selectedConcernId = ref.watch(concernProvider);
    
    final selectedConcern = concerns.firstWhere(
      (c) => c.id == selectedConcernId,
      orElse: () => const Concern(id: '', title: 'General', icon: Icons.error),
    );

    if (doctor == null) {
      return Scaffold(
        appBar: AppBar(leading: const BackButton()),
        body: const Center(child: Text("No doctor selected")),
      );
    }

    return Scaffold(
      backgroundColor: appColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const HeroWidget(title: "Your Concern", showBackButton: true),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Doctor Info
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          doctor.imageUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(width: 50, height: 50, color: Colors.grey[300]),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(doctor.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appColors.text)),
                          const SizedBox(height: 2),
                          Text(doctor.specialization, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                          const SizedBox(height: 2),
                          Text("Instant Call - ₹ 15/min", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Concern Display
                  Text("Selected concern", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      selectedConcern.title,
                      style: TextStyle(color: appColors.text, fontWeight: FontWeight.w500, fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Severity Slider
                  Text("Select severity of your concern", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: appColors.text)),
                  const SizedBox(height: 16),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Colors.grey[300],
                      inactiveTrackColor: Colors.grey[300],
                      thumbColor: appColors.primary,
                      trackHeight: 4.0,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10.0),
                      overlayColor: appColors.primary.withOpacity(0.2),
                    ),
                    child: Slider(
                      value: _severity,
                      min: 0,
                      max: 2,
                      divisions: 2,
                      onChanged: (value) {
                        setState(() {
                          _severity = value;
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Mild", style: TextStyle(color: _severity == 0 ? appColors.primary : Colors.grey[600], fontWeight: _severity == 0 ? FontWeight.bold : FontWeight.normal)),
                        Text("Moderate", style: TextStyle(color: _severity == 1 ? appColors.primary : Colors.grey[600], fontWeight: _severity == 1 ? FontWeight.bold : FontWeight.normal)),
                        Text("Severe", style: TextStyle(color: _severity == 2 ? appColors.primary : Colors.grey[600], fontWeight: _severity == 2 ? FontWeight.bold : FontWeight.normal)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Duration Input
                  Text("How long have you been facing?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: appColors.text)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: appColors.primary),
                      ),
                      suffixIcon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[600]),
                    ),
                    style: TextStyle(color: appColors.text, fontWeight: FontWeight.w500, fontSize: 16),
                  ),
                  const SizedBox(height: 16),

                  // Duration Unit Radio Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildRadioButton("Days", appColors),
                      _buildRadioButton("Weeks", appColors),
                      _buildRadioButton("Months", appColors),
                      _buildRadioButton("Year", appColors),
                    ],
                  ),
                  
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          
          // Proceed Button
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                   ref.read(appointmentProvider.notifier).updateAppointment(
                     severity: _severity,
                     duration: _durationController.text,
                     durationType: _durationUnit,
                     concernId: selectedConcernId,
                   );
                   Navigator.pushNamed(context, '/basic_info_confirmation');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: appColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 0,
                ),
                child: const Text("Proceed", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadioButton(String value, AppColors appColors) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _durationUnit = value;
        });
      },
      child: Row(
        children: [
          Container(
            height: 20,
            width: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _durationUnit == value ? appColors.primary : Colors.grey,
                width: 1.5,
              ),
            ),
            padding: const EdgeInsets.all(3),
            child: _durationUnit == value 
              ? Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: appColors.primary,
                  ),
                )
              : null,
          ),
          const SizedBox(width: 8),
          Text(value, style: TextStyle(color: appColors.text, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
