
import 'package:flutter/material.dart';
import '../../../../utils/form_validators.dart';

class GstInformationSection extends StatelessWidget {
  final bool isGstRegistered;
  final ValueChanged<bool> onRegistrationChanged;
  final TextEditingController gstinController;
  final String stateCode;

  const GstInformationSection({
    super.key,
    required this.isGstRegistered,
    required this.onRegistrationChanged,
    required this.gstinController,
    required this.stateCode,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF0B2C5D);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'GST Information',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: primary,
          ),
        ),

        const SizedBox(height: 12),

        Card(
          elevation: 0,
          child: SwitchListTile(
            title: const Text(
              'GST Registered?',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              isGstRegistered
                  ? 'Registered Customer'
                  : 'Unregistered Customer',
            ),
            value: isGstRegistered,
            activeColor: Colors.green,
            onChanged: onRegistrationChanged,
          ),
        ),

        if (isGstRegistered) ...[
          const SizedBox(height: 16),

          TextFormField(
            controller: gstinController,
            textCapitalization: TextCapitalization.characters,
            maxLength: 15,
            validator: (value) =>
                FormValidators.gstin(value, stateCode),
            decoration: const InputDecoration(
              labelText: 'GSTIN',
              hintText: 'Enter 15 digit GSTIN',
              prefixIcon: Icon(Icons.verified_outlined),
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ],
      ],
    );
  }
}
