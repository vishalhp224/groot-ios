
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class MoneyBottomSheet extends StatefulWidget {
  final dynamic initialAmount;
  final ValueChanged<double> onSave;

  const MoneyBottomSheet({
    super.key,
    required this.initialAmount,
    required this.onSave,
  });

  @override
  State<MoneyBottomSheet> createState() =>
      _MoneyBottomSheetState();
}

class _MoneyBottomSheetState extends State<MoneyBottomSheet> {
  late final TextEditingController amountController;

  @override
  void initState() {
    super.initState();

    final amount =
        double.tryParse(widget.initialAmount.toString()) ?? 0.0;

    amountController = TextEditingController(
      text: amount == 0 ? '' : amount.toString(),
    );
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  void saveBalance() {
    final amount =
    double.tryParse(amountController.text.trim());

    if (amount == null || !amount.isFinite || amount < 0) {
      Get.snackbar(
        'Invalid Balance',
        'Please enter a valid amount',
      );
      return;
    }
    widget.onSave(amount);
print('navigation $amount');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(25),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    'Set Opening Balance',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: amountController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Enter Balance',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: saveBalance,
                    child: const Text('Save Balance'),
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