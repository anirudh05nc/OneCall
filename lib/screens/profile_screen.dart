import 'package:callone/app_styles/app_colors.dart';
import 'package:callone/services/auth_service.dart';
import 'package:callone/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:top_snackbar_flutter/custom_snack_bar.dart';
import 'package:top_snackbar_flutter/top_snack_bar.dart';

import '../widgets/app_bar.dart';
import 'wallet_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  String _selectedGender = 'Male';
  bool _isLoading = false;
  bool _isInitialized = false;
  double _walletBalance = 0.0;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _loadExistingData(Map<String, dynamic>? data) {
    if (data != null) {
      if (!_isInitialized) {
        _nameController.text = data['name']?.toString() ?? '';
        _ageController.text = data['age']?.toString() ?? '';
        _heightController.text = data['height']?.toString() ?? '';
        _weightController.text = data['weight']?.toString() ?? '';
        _selectedGender = data['gender']?.toString() ?? 'Male';
        _isInitialized = true;
      }
      _walletBalance = (data['walletBalance'] ?? 0.0).toDouble();
    }
  }

  void _saveProfile() async {
    if (_nameController.text.isEmpty ||
        _ageController.text.isEmpty ||
        _heightController.text.isEmpty ||
        _weightController.text.isEmpty) {
      showTopSnackBar(
        Overlay.of(context),
        const CustomSnackBar.error(message: "Please fill all details"),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = ref.read(authServiceProvider).currentUser;
      if (user != null) {
        await ref.read(userServiceProvider).saveUserProfile(
          uid: user.uid,
          name: _nameController.text.trim(),
          gender: _selectedGender,
          age: int.parse(_ageController.text.trim()),
          height: double.parse(_heightController.text.trim()),
          weight: double.parse(_weightController.text.trim()),
        );
        if (mounted) {
           showTopSnackBar(
            Overlay.of(context),
            const CustomSnackBar.success(message: "Profile updated successfully"),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showTopSnackBar(
          Overlay.of(context),
          CustomSnackBar.error(message: e.toString()),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = ref.watch(appColorsProvider);
    final user = ref.watch(authServiceProvider).currentUser;
    
    if (user != null) {
      final profileState = ref.watch(userProfileProvider(user.uid));
      profileState.whenData((snapshot) {
        final data = snapshot.data() as Map<String, dynamic>?;
        _loadExistingData(data);
      });
    }

    return Scaffold(
      backgroundColor: appColors.background,
      appBar: AppAppBar(name: 'PROFILE',),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Wallet Card
                  Card(
                    elevation: 0,
                    color: appColors.primary.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(45),
                      side: BorderSide(color: appColors.primary.withOpacity(0.2)),
                    ),
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const WalletScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(45),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: FittedBox(
                          child: Row(
                            children: [
                            CircleAvatar(
                              backgroundColor: appColors.primary,
                              child: const Icon(Icons.account_balance_wallet, color: Colors.white),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Wallet Balance",
                                  style: TextStyle(
                                    color: appColors.text.withOpacity(0.7),
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  "₹${_walletBalance.toStringAsFixed(2)}",
                                  style: TextStyle(
                                    color: appColors.text,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 75,),
                              IconButton(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      final TextEditingController amountController = TextEditingController();
                                      return AlertDialog(
                                        title: const Text("Recharge Wallet"),
                                        content: TextField(
                                          controller: amountController,
                                          keyboardType: TextInputType.number,
                                          decoration: InputDecoration(
                                            labelText: "Enter Amount",
                                            prefixText: "₹ ",
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context),
                                            child: const Text("Cancel"),
                                          ),
                                          ElevatedButton(
                                            onPressed: () async {
                                              final amount = double.tryParse(amountController.text);
                                              if (amount == null || amount <= 0) {
                                                if (context.mounted) {
                                                  showTopSnackBar(
                                                    Overlay.of(context),
                                                    const CustomSnackBar.error(message: "Please enter a valid amount"),
                                                  );
                                                }
                                                return;
                                              }

                                              Navigator.pop(context); // Close dialog first

                                              final user = ref.read(authServiceProvider).currentUser;
                                              if (user != null) {
                                                try {
                                                  await ref.read(userServiceProvider).rechargeWallet(user.uid, amount);
                                                  if (context.mounted) {
                                                    showTopSnackBar(
                                                      Overlay.of(context),
                                                      CustomSnackBar.success(message: "Wallet recharged with ₹$amount"),
                                                    );
                                                  }
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    showTopSnackBar(
                                                      Overlay.of(context),
                                                      CustomSnackBar.error(message: "Failed to recharge: $e"),
                                                    );
                                                  }
                                                }
                                              }
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: appColors.primary,
                                            ),
                                            child: Text("Proceed", style: TextStyle(color: appColors.themeColor),),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                                icon: Tooltip(
                                  message: "Add Money",
                                  child: Icon(
                                    Icons.add_circle_outline,
                                    size: 40,
                                    color: appColors.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: "Name",
                      prefixIcon: Icon(Icons.person_outline, color: appColors.primary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    style: TextStyle(color: appColors.text),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedGender,
                    decoration: InputDecoration(
                      labelText: "Gender",
                      prefixIcon: Icon(Icons.people_outline, color: appColors.primary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    style: TextStyle(color: appColors.text),
                    items: ['Male', 'Female', 'Others']
                        .map((label) => DropdownMenuItem(
                              value: label,
                              child: Text(label, style: TextStyle(color: appColors.text),),
                            ))
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedGender = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Age",
                      prefixIcon: Icon(Icons.calendar_today_outlined, color: appColors.primary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    style: TextStyle(color: appColors.text),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _heightController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: "Height (cm)",
                            prefixIcon: Icon(Icons.height, color: appColors.primary),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
                          ),
                          style: TextStyle(color: appColors.text),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _weightController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: "Weight (kg)",
                            prefixIcon: Icon(Icons.monitor_weight_outlined, color: appColors.primary),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
                          ),
                          style: TextStyle(color: appColors.text),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: appColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Save Changes", style: TextStyle(fontSize: 18)),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => ref.read(authServiceProvider).signOut(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                child: const Text("Logout", style: TextStyle(fontSize: 18)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
