
import 'package:flutter/material.dart';
import '../../../../utils/form_validators.dart';

class CustomerInfoSection extends StatelessWidget {
  final String customerType;
  final ValueChanged<String?> onTypeChanged;
  final TextEditingController nameController;
  final TextEditingController mobileController;

  const CustomerInfoSection({
    super.key,
    required this.customerType,
    required this.onTypeChanged,
    required this.nameController,
    required this.mobileController,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF0B2C5D);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Customer Information',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: primary,
          ),
        ),
        const SizedBox(height: 16),

        // DropdownButtonFormField<String>(
        //   value: customerType,
        //   isExpanded: true,
        //   decoration: const InputDecoration(
        //     labelText: 'Customer Type',
        //     border: OutlineInputBorder(),
        //   ),
        //   items: [
        //     'Distributor',
        //     'Dealer',
        //     'Customer',
        //   ].map((item) {
        //     return DropdownMenuItem(
        //       value: item,
        //       child: Text(item),
        //     );
        //   }).toList(),
        //   onChanged: onTypeChanged,
        // ),
        //
        // const SizedBox(height: 16),

        TextFormField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          validator: (v) =>
              FormValidators.requiredField(v, 'Customer Name'),
          decoration: const InputDecoration(
            labelText: 'Customer / Firm Name',
            prefixIcon: Icon(Icons.business),
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: mobileController,
          keyboardType: TextInputType.phone,
          maxLength: 10,
          validator: FormValidators.mobile,
          decoration: const InputDecoration(
            labelText: 'Mobile Number',
            prefixIcon: Icon(Icons.phone_android),
            border: OutlineInputBorder(),
            counterText: '',
          ),
        ),
      ],
    );
  }
}
