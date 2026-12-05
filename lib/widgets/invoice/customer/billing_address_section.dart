
import 'package:flutter/material.dart';

import '../../../../constants/indian_states.dart';
import '../../../../utils/form_validators.dart';

class BillingAddressSection extends StatelessWidget {
  // Billing Address Controllers
  final TextEditingController addressController;
  final TextEditingController cityController;
  final TextEditingController districtController;
  final TextEditingController pincodeController;

  // Billing State
  final String selectedState;

  // Shipping Address Controllers
  final TextEditingController shippingAddressController;
  final TextEditingController shippingCityController;
  final TextEditingController shippingDistrictController;
  final TextEditingController shippingPincodeController;

  // Shipping State
  final String shippingState;
  final ValueChanged<String?> onShippingStateChanged;

  // Same Address Toggle
  final bool isShippingSameAsBilling;
  final ValueChanged<bool> onShippingSameAsBillingChanged;

  const BillingAddressSection({
    super.key,

    // Billing Address
    required this.addressController,
    required this.cityController,
    required this.districtController,
    required this.pincodeController,
    required this.selectedState,

    // Shipping Address
    required this.shippingAddressController,
    required this.shippingCityController,
    required this.shippingDistrictController,
    required this.shippingPincodeController,
    required this.shippingState,
    required this.onShippingStateChanged,

    // Toggle
    required this.isShippingSameAsBilling,
    required this.onShippingSameAsBillingChanged,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF0B2C5D);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // ------------------------------------------
        // BILLING ADDRESS
        // ------------------------------------------

        const Text(
          'Billing Address',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: primary,
          ),
        ),

        const SizedBox(height: 16),

        // Full Address - Single Line
        TextFormField(
          controller: addressController,
          textCapitalization: TextCapitalization.words,
          minLines: 1,
          maxLines: 1,
          validator: (v) =>
              FormValidators.requiredField(v, 'Address'),
          decoration: const InputDecoration(
            labelText: 'Full Address',
            prefixIcon: Icon(Icons.home_outlined),
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        // City
        TextFormField(
          controller: cityController,
          textCapitalization: TextCapitalization.words,
          validator: (v) =>
              FormValidators.requiredField(v, 'City'),
          decoration: const InputDecoration(
            labelText: 'City',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        // District
        TextFormField(
          controller: districtController,
          textCapitalization: TextCapitalization.words,
          validator: (v) =>
              FormValidators.requiredField(v, 'District'),
          decoration: const InputDecoration(
            labelText: 'District',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        // Billing State - Read Only Text
        InputDecorator(
          decoration: const InputDecoration(
            labelText: 'State',
            border: OutlineInputBorder(),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              selectedState,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // PIN Code
        TextFormField(
          controller: pincodeController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          validator: FormValidators.pincode,
          decoration: const InputDecoration(
            labelText: 'PIN Code',
            counterText: '',
            prefixIcon: Icon(Icons.pin_drop_outlined),
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        // ------------------------------------------
        // SHIPPING ADDRESS TOGGLE
        // ------------------------------------------

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.shade300,
            ),
          ),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            activeColor: Colors.green,
            title: const Text(
              'Shipping Address Same as Billing',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: const Text(
              'Use billing address for delivery',
              style: TextStyle(fontSize: 12),
            ),
            value: isShippingSameAsBilling,
            onChanged: onShippingSameAsBillingChanged,
          ),
        ),

        // ------------------------------------------
        // SEPARATE SHIPPING ADDRESS
        // ------------------------------------------

        if (!isShippingSameAsBilling) ...[

          const SizedBox(height: 24),

          const Text(
            'Shipping Address',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: primary,
            ),
          ),

          const SizedBox(height: 16),

          // Shipping Full Address
          TextFormField(
            controller: shippingAddressController,
            textCapitalization: TextCapitalization.words,
            minLines: 1,
            maxLines: 1,
            validator: (v) =>
                FormValidators.requiredField(
                  v,
                  'Shipping Address',
                ),
            decoration: const InputDecoration(
              labelText: 'Shipping Full Address',
              prefixIcon: Icon(Icons.local_shipping_outlined),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          // Shipping City
          TextFormField(
            controller: shippingCityController,
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                FormValidators.requiredField(
                  v,
                  'Shipping City',
                ),
            decoration: const InputDecoration(
              labelText: 'Shipping City',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          // Shipping District
          TextFormField(
            controller: shippingDistrictController,
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                FormValidators.requiredField(
                  v,
                  'Shipping District',
                ),
            decoration: const InputDecoration(
              labelText: 'Shipping District',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          // Shipping State
          DropdownButtonFormField<String>(
            value: IndianStates.names.contains(shippingState)
                ? shippingState
                : null,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Shipping State',
              border: OutlineInputBorder(),
            ),
            items: IndianStates.names.map((state) {
              return DropdownMenuItem<String>(
                value: state,
                child: Text(state),
              );
            }).toList(),
            onChanged: onShippingStateChanged,
          ),

          const SizedBox(height: 16),

          // Shipping PIN Code
          TextFormField(
            controller: shippingPincodeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            validator: FormValidators.pincode,
            decoration: const InputDecoration(
              labelText: 'Shipping PIN Code',
              counterText: '',
              prefixIcon: Icon(Icons.pin_drop_outlined),
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ],
    );
  }
}
