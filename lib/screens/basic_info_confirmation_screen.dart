import 'package:callone/app_styles/app_colors.dart';
import 'package:callone/providers/selected_doctor_provider.dart';
import 'package:callone/screens/payment_screen.dart';
import 'package:callone/screens/profile_screen.dart';
import 'package:callone/services/auth_service.dart';
import 'package:callone/services/user_service.dart';
import 'package:callone/widgets/hero_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BasicInfoConfirmationScreen extends ConsumerWidget {
  const BasicInfoConfirmationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = ref.watch(appColorsProvider);
    final doctor = ref.watch(selectedDoctorProvider);
    final user = ref.watch(authServiceProvider).currentUser;

    return Scaffold(
      backgroundColor: appColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch      ,
        children: [
          const HeroWidget(title: "Basic Info", showBackButton: true),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Doctor Info Card
                  if (doctor != null)
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            doctor.imageUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(width: 60, height: 60, color: Colors.grey[300]),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(doctor.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: appColors.text)),
                            const SizedBox(height: 2),
                            Text("${doctor.specialization}", style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                            const SizedBox(height: 2),
                            Text("Instant Call - ₹ ${doctor.videoConsultationPrice.toInt()}/min", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                          ],
                        ),
                      ],
                    ),
                  
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Please confirm your basic information",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: appColors.text),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const ProfileScreen()),
                          );
                        },
                        icon: Icon(Icons.edit_outlined, color: appColors.primary, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (user != null)
                    ref.watch(userProfileProvider(user.uid)).when(
                      data: (snapshot) {
                        final data = snapshot.data() as Map<String, dynamic>? ?? {};
                        return Column(
                          children: [
                            _buildInfoField("Gender", data['gender'] ?? 'Not specified', appColors, context),
                            const SizedBox(height: 16),
                            _buildInfoField("Age", "${data['age'] ?? '--'} years", appColors, context),
                            const SizedBox(height: 16),
                            _buildInfoField("Height", "${data['height'] ?? '--'} cms", appColors, context),
                            const SizedBox(height: 16),
                            _buildInfoField("Weight", "${data['weight'] ?? '--'} kg", appColors, context),
                          ],
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Text("Error loading data: $err"),
                    ),
                ],
              ),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const PaymentScreen()),
                  );

                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: appColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text("Confirm", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoField(String label, String value, AppColors appColors, BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appColors.background2.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                const SizedBox(height: 4),
                Text(value, style: TextStyle(color: appColors.text, fontSize: 16, fontWeight: FontWeight.w500)),
              ],
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
          ],
        ),
      ),
    );
  }
}
