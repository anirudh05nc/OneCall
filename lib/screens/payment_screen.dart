import 'package:callone/app_styles/app_colors.dart';
import 'package:callone/providers/selected_doctor_provider.dart';
import 'package:callone/services/auth_service.dart';
import 'package:callone/services/booking_service.dart';
import 'package:callone/providers/appointment_provider.dart';
import 'package:callone/services/user_service.dart';
import 'package:callone/providers/last_payment_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/app_bar.dart';

class PaymentScreen extends ConsumerWidget {
  const PaymentScreen({super.key});

  @override

  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = ref.watch(appColorsProvider);
    final doctor = ref.watch(selectedDoctorProvider);
    final user = ref.watch(authServiceProvider).currentUser;
    final appointment = ref.watch(appointmentProvider); // Watch appointment for UI updates

    return Scaffold(
      backgroundColor: appColors.background,
      appBar: AppAppBar(
        name: 'Payment',
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: appColors.themeColor),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  // Main Info Card
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                    decoration: BoxDecoration(
                      color: appColors.background2,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: Column(
                      children: [
                        // Doctor Profile Image with Checkmark
                        Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(40),
                                child: doctor != null
                                    ? Image.network(
                                        doctor.imageUrl,
                                        width: 140,
                                        height: 140,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          width: 140,
                                          height: 140,
                                          color: Colors.grey[300],
                                          child: const Icon(Icons.person, size: 70),
                                        ),
                                      )
                                    : Container(
                                        width: 140,
                                        height: 140,
                                        color: Colors.grey[300],
                                        child: const Icon(Icons.person, size: 70),
                                      ),
                              ),
                            ),
                            Transform.translate(
                              offset: const Offset(0, 15),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(2),
                                child: const Icon(
                                  Icons.check_circle, 
                                  color: Color(0xff67B26F), 
                                  size: 44,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 48),
                        
                        // Detail Rows
                        _buildDetailRow("Expert", doctor?.name ?? "Dr. Prem", appColors),
                        const SizedBox(height: 18),
                        _buildDetailRow(
                          "Appointment Date", 
                          appointment?.date != null 
                              ? "${appointment!.date.day}/${appointment.date.month}/${appointment.date.year}" 
                              : "---", 
                          appColors
                        ),
                        const SizedBox(height: 18),
                        _buildDetailRow("Appointment Time", appointment?.time ?? "---", appColors),
                        const SizedBox(height: 18),
                        _buildDetailRow("Consultation Type", appointment?.consultationType.isNotEmpty == true ? appointment!.consultationType : "Video Consultation", appColors),
                        const SizedBox(height: 18),
                        
                        if (user != null)
                          ref.watch(userProfileProvider(user.uid)).when(
                                data: (snapshot) {
                                  final data = snapshot.data() as Map<String, dynamic>? ?? {};
                                  final balance = data['walletBalance'] ?? 0;
                                  return _buildDetailRow("Current Wallet Balance", "₹ ${balance.toInt()}", appColors);
                                },
                                loading: () => _buildDetailRow("Current Wallet Balance", "₹ ---", appColors),
                                error: (_, __) => _buildDetailRow("Current Wallet Balance", "Error", appColors),
                              ),
                        const SizedBox(height: 18),
                        _buildDetailRow("Consultation Fee", "₹ ${appointment?.consultationType == 'Video' ? doctor?.videoConsultationPrice.toInt() : doctor?.phoneConsultationPrice.toInt()}", appColors),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Bottom Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () async {
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("User not logged in")));
                    return;
                  }
                  
                  // Update appointment with missing IDs and emails
                  if (doctor != null) {
                    ref.read(appointmentProvider.notifier).updateAppointment(
                      patientId: user.uid,
                      doctorId: doctor.id,
                      userEmail: user.email ?? '',
                      doctorEmail: doctor.email ?? '',
                    );
                  }

                  // Re-read updated appointment
                  final updatedAppointment = ref.read(appointmentProvider);

                  if (updatedAppointment != null) {
                    try {
                      // Validate Wallet Balance
                      final userDoc = await ref.read(userServiceProvider).getUserProfile(user.uid);
                      final userData = userDoc.data() as Map<String, dynamic>? ?? {};
                      final double balance = (userData['walletBalance'] ?? 0).toDouble();
                      final double price = appointment!.consultationType == 'Video'
                          ? doctor!.videoConsultationPrice
                          : doctor!.phoneConsultationPrice;

                      if (balance < price) {
                         if (context.mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(
                             SnackBar(
                               content: Text("Insufficient balance. Required: ₹${price.toInt()}, Available: ₹${balance.toInt()}"),
                               backgroundColor: Colors.red,
                             )
                           );
                         }
                         return;
                      }

                      // Show loading indicator if needed
                      await BookingService().bookAppointment(updatedAppointment, price);
                      
                      // Save paid amount for success screen
                      ref.read(lastPaymentProvider.notifier).state = price;

                      if (context.mounted) {
                         Navigator.pushNamed(context, '/payment_success');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Booking failed: $e")));
                      }
                    }
                  } else {
                     ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No appointment details found")));
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: appColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
                child: const Text("Make Payment", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, AppColors appColors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: appColors.text, // Adjust based on theme logic
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
