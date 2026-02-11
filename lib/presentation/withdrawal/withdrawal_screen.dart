import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';
import 'package:provider/provider.dart';

import '../../data/services/api_service.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/supabase_service.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/transaction_provider.dart';

/// Withdrawal screen - REAL withdrawals to M-Pesa via Paystack
/// Uses real Supabase data and real backend API
class WithdrawalScreen extends StatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  final ApiService _apiService = ApiService();
  final SupabaseService _supabaseService = SupabaseService();

  bool _isLoading = false;
  bool _isLoadingBalance = true;
  double _availableBalance = 0;
  String _userPhone = '';
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoadingBalance = true);

    try {
      // Get user profile
      final profile = await AuthService.instance.getUserProfile();
      if (profile != null) {
        _userPhone = profile.phoneNumber ?? '';
        _userId = AuthService.instance.userId ?? '';
        _phoneController.text = _formatPhoneForDisplay(_userPhone);
      }

      // Get REAL balance from Supabase via provider
      if (mounted) {
        final provider = context.read<TransactionProvider>();
        // Ensure transactions are loaded
        if (provider.transactions.isEmpty && _userPhone.isNotEmpty) {
          await provider.loadTransactions(phoneNumber: _userPhone);
        }
        _availableBalance = provider.totalSaved;
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
      if (mounted) {
        _showError('Failed to load balance. Pull down to refresh.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingBalance = false);
      }
    }
  }

  String _formatPhoneForDisplay(String phone) {
    if (phone.startsWith('254')) {
      return '0${phone.substring(3)}';
    }
    return phone;
  }

  String _formatPhoneForApi(String phone) {
    phone = phone.replaceAll(' ', '').replaceAll('-', '');
    if (phone.startsWith('0')) {
      return '254${phone.substring(1)}';
    }
    if (phone.startsWith('+254')) {
      return phone.substring(1);
    }
    if (phone.startsWith('+')) {
      return phone.substring(1);
    }
    return phone;
  }

  Future<void> _handleWithdraw() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text) ?? 0;
    final phone = _formatPhoneForApi(_phoneController.text);

    // Validate against real balance
    if (amount > _availableBalance) {
      _showError(
          'Insufficient balance. You have KES ${_availableBalance.toStringAsFixed(0)} available.');
      return;
    }

    if (amount < 10) {
      _showError('Minimum withdrawal is KES 10');
      return;
    }

    // Show confirmation dialog
    final confirmed = await _showConfirmDialog(amount, phone);
    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      print('💸 Initiating withdrawal: KES $amount to $phone');

      // Step 1: Call backend API to initiate Paystack transfer
      final result = await _apiService.withdrawToMpesa(
        phoneNumber: phone,
        amount: amount,
        userId: _userId,
        reason: 'Haba Haba Savings Withdrawal',
      );

      print('📡 Withdrawal response: $result');

      if (result['success'] == true) {
        // Step 2: Record withdrawal transaction in Supabase
        final withdrawalTransaction = TransactionModel(
          id: '',
          userId: _userId,
          phoneNumber: _userPhone,
          amountSpent: 0, // No spend for withdrawal
          amountSaved: -amount, // Negative = withdrawal
          roundedTo: 0,
          aiReason: 'Withdrawal to M-Pesa | Ref: ${result['reference']}',
          status: 'completed',
          mpesaTransactionId: result['reference'] ??
              'WD_${DateTime.now().millisecondsSinceEpoch}',
          createdAt: DateTime.now(),
        );

        await _supabaseService.createTransaction(withdrawalTransaction);
        print('💾 Withdrawal recorded in Supabase');

        // Step 3: Refresh balance from provider
        if (mounted) {
          final provider = context.read<TransactionProvider>();
          await provider.loadTransactions(phoneNumber: _userPhone);
          setState(() {
            _availableBalance = provider.totalSaved;
          });
        }

        _showSuccess('KES ${amount.toStringAsFixed(0)} sent to M-Pesa!');
        _amountController.clear();
      } else {
        // Handle error from backend
        final errorMsg =
            result['error'] ?? result['message'] ?? 'Withdrawal failed';
        _showError(_getReadableError(errorMsg));
      }
    } catch (e) {
      print('❌ Withdrawal error: $e');
      _showError(_getReadableError(e.toString()));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getReadableError(String error) {
    final errorLower = error.toLowerCase();

    if (errorLower.contains('insufficient') || errorLower.contains('balance')) {
      return 'Insufficient funds in payment system. Please contact support.';
    }
    if (errorLower.contains('network') ||
        errorLower.contains('connection') ||
        errorLower.contains('socket') ||
        errorLower.contains('failed host')) {
      return 'No internet connection. Please check your network.';
    }
    if (errorLower.contains('timeout')) {
      return 'Request timed out. Please try again.';
    }
    if (errorLower.contains('recipient') || errorLower.contains('resolve')) {
      return 'Could not verify phone number. Please check and try again.';
    }
    if (errorLower.contains('disabled')) {
      return 'Withdrawals temporarily unavailable. Please try later.';
    }
    if (errorLower.contains('null') || errorLower.contains('type \'')) {
      return 'Something went wrong. Please try again.';
    }

    // Clean up error message
    String cleanError = error;
    if (cleanError.contains('Exception:')) {
      cleanError = cleanError.replaceAll('Exception:', '').trim();
    }

    return cleanError.length > 80
        ? 'Withdrawal failed. Please try again.'
        : cleanError;
  }

  Future<bool> _showConfirmDialog(double amount, String phone) async {
    final displayPhone = phone.startsWith('254') ? '+$phone' : phone;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF00A651).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.account_balance_wallet,
                  color: Color(0xFF00A651)),
            ),
            const SizedBox(width: 12),
            const Text('Confirm Withdrawal'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    'KES ${amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF262626),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.phone_android,
                          size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        displayPhone,
                        style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 20, color: Colors.blue[700]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Money will be sent to your M-Pesa within seconds.',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.send, size: 18),
            label: const Text('Withdraw'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A651),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ $message'),
        backgroundColor: const Color(0xFFEF4444),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ $message'),
        backgroundColor: const Color(0xFF00A651),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _setQuickAmount(double amount) {
    if (amount <= _availableBalance && amount > 0) {
      _amountController.text = amount.toStringAsFixed(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF262626)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Withdraw',
          style: TextStyle(
            color: const Color(0xFF262626),
            fontWeight: FontWeight.bold,
            fontSize: 16.sp,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadUserData,
        color: const Color(0xFF00A651),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(4.w),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Available balance card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(5.w),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00A651), Color(0xFF00C853)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Available Balance',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 12.sp,
                        ),
                      ),
                      SizedBox(height: 1.h),
                      _isLoadingBalance
                          ? const SizedBox(
                              height: 40,
                              width: 40,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'KES ${_availableBalance.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ],
                  ),
                ),

                SizedBox(height: 4.h),

                // Amount input
                Text(
                  'Amount to withdraw',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF262626),
                  ),
                ),
                SizedBox(height: 1.h),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style:
                      TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    prefixText: 'KES ',
                    prefixStyle: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF262626),
                    ),
                    hintText: '0',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E5E5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E5E5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: Color(0xFF00A651), width: 2),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty)
                      return 'Please enter an amount';
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0)
                      return 'Please enter a valid amount';
                    if (amount < 10) return 'Minimum withdrawal is KES 10';
                    if (amount > _availableBalance)
                      return 'Insufficient balance';
                    return null;
                  },
                ),

                SizedBox(height: 2.h),

                // Quick amount buttons
                Wrap(
                  spacing: 2.w,
                  runSpacing: 1.h,
                  children: [100, 500, 1000].map((amount) {
                    final isDisabled = amount > _availableBalance;
                    return GestureDetector(
                      onTap: isDisabled
                          ? null
                          : () => _setQuickAmount(amount.toDouble()),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 1.h),
                        decoration: BoxDecoration(
                          color: isDisabled ? Colors.grey[200] : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDisabled
                                ? Colors.grey[300]!
                                : const Color(0xFF00A651),
                          ),
                        ),
                        child: Text(
                          'KES $amount',
                          style: TextStyle(
                            color: isDisabled
                                ? Colors.grey[400]
                                : const Color(0xFF00A651),
                            fontWeight: FontWeight.w600,
                            fontSize: 10.sp,
                          ),
                        ),
                      ),
                    );
                  }).toList()
                    ..add(
                      GestureDetector(
                        onTap: _availableBalance > 0
                            ? () => _setQuickAmount(_availableBalance)
                            : null,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 4.w, vertical: 1.h),
                          decoration: BoxDecoration(
                            color: _availableBalance > 0
                                ? Colors.white
                                : Colors.grey[200],
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _availableBalance > 0
                                  ? const Color(0xFF00A651)
                                  : Colors.grey[300]!,
                            ),
                          ),
                          child: Text(
                            'Max',
                            style: TextStyle(
                              color: _availableBalance > 0
                                  ? const Color(0xFF00A651)
                                  : Colors.grey[400],
                              fontWeight: FontWeight.w600,
                              fontSize: 10.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                ),

                SizedBox(height: 4.h),

                // Phone input
                Text(
                  'M-Pesa Phone Number',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF262626),
                  ),
                ),
                SizedBox(height: 1.h),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.phone_android,
                        color: Color(0xFF737373)),
                    hintText: '07XXXXXXXX',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E5E5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E5E5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: Color(0xFF00A651), width: 2),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty)
                      return 'Please enter phone number';
                    final cleaned = value.replaceAll(RegExp(r'[\s\-]'), '');
                    if (cleaned.length < 9 || cleaned.length > 13)
                      return 'Invalid phone number';
                    return null;
                  },
                ),

                SizedBox(height: 4.h),

                // Withdraw button
                SizedBox(
                  width: double.infinity,
                  height: 6.h,
                  child: ElevatedButton(
                    onPressed: (_isLoading ||
                            _isLoadingBalance ||
                            _availableBalance <= 0)
                        ? null
                        : _handleWithdraw,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A651),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      disabledBackgroundColor: Colors.grey[300],
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            'Withdraw to M-Pesa',
                            style: TextStyle(
                                fontSize: 14.sp, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),

                SizedBox(height: 2.h),

                // Info note
                Container(
                  padding: EdgeInsets.all(3.w),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 20, color: Colors.blue[700]),
                      SizedBox(width: 2.w),
                      Expanded(
                        child: Text(
                          'Withdrawals are processed via M-Pesa. Standard charges may apply.',
                          style: TextStyle(
                              color: Colors.blue[700], fontSize: 10.sp),
                        ),
                      ),
                    ],
                  ),
                ),

                // Show message if balance is 0
                if (_availableBalance <= 0 && !_isLoadingBalance)
                  Container(
                    margin: EdgeInsets.only(top: 2.h),
                    padding: EdgeInsets.all(3.w),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber,
                            size: 20, color: Colors.orange[700]),
                        SizedBox(width: 2.w),
                        Expanded(
                          child: Text(
                            'No savings available to withdraw. Start saving to build your balance!',
                            style: TextStyle(
                                color: Colors.orange[700], fontSize: 10.sp),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
