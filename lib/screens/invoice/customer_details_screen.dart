
import 'package:flutter/material.dart';

import '../../models/customer_details.dart';
import '../../constants/indian_states.dart';

import '../../widgets/invoice/customer/customer_info_section.dart';
import '../../widgets/invoice/customer/billing_address_section.dart';
import '../../widgets/invoice/customer/gst_information_section.dart';
import 'invoice_details_screen.dart';

class CustomerDetailsScreen extends StatefulWidget {
  // Invoice calculation data from GenerateInvoiceScreen.
  final Map<String, dynamic> invoiceSummary;

  // Sends customer details to the parent screen.
  final void Function(
      CustomerDetails customer,
      Map<String, dynamic> invoiceSummary,
      ) onContinue;

  const CustomerDetailsScreen({
    super.key,
    required this.invoiceSummary,
    required this.onContinue,
  });

  @override
  State<CustomerDetailsScreen> createState() =>
      _CustomerDetailsScreenState();
}

class _CustomerDetailsScreenState
    extends State<CustomerDetailsScreen> {

  final _formKey = GlobalKey<FormState>();

  // Customer Controllers
  final nameController = TextEditingController();
  final mobileController = TextEditingController();

  // Billing Address Controllers
  final addressController = TextEditingController();
  final cityController = TextEditingController();
  final districtController = TextEditingController();
  final pincodeController = TextEditingController();

  // Shipping Address Controllers
  final shippingAddressController = TextEditingController();
  final shippingCityController = TextEditingController();
  final shippingDistrictController = TextEditingController();
  final shippingPincodeController = TextEditingController();

  // GST Controller
  final gstinController = TextEditingController();

  String customerType = 'Distributor';

  // Billing State
  String selectedState = 'Uttar Pradesh';

  // Shipping State
  String shippingState = 'Uttar Pradesh';

  bool isGstRegistered = true;

  // Shipping Address Same as Billing
  bool isShippingSameAsBilling = true;

  // --------------------------------------------------
  // INITIALIZE SELECTED STATE
  // --------------------------------------------------


  @override
  void initState() {
    super.initState();

    final previousState =
    widget.invoiceSummary['customerState']?.toString().trim();

    if (previousState != null &&
        IndianStates.getCode(previousState) != null) {
      selectedState = previousState;
    }

    // Initially Shipping State will match Generate Invoice State.
    shippingState = selectedState;
  }

  // --------------------------------------------------
  // CONTINUE TO NEXT SCREEN
  // --------------------------------------------------

  Future<void> continueToNextScreen() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Billing State Code
    final stateCode = IndianStates.getCode(selectedState);

    if (stateCode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a valid state.'),
        ),
      );
      return;
    }

    // Shipping State Code
    final effectiveShippingState =
    isShippingSameAsBilling ? selectedState : shippingState;

    final shippingStateCode =
    IndianStates.getCode(effectiveShippingState);

    if (shippingStateCode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a valid shipping state.'),
        ),
      );
      return;
    }

    // Create Customer Details
    final customer = CustomerDetails(
      customerType: customerType,
      name: nameController.text.trim(),
      mobile: mobileController.text.trim(),

      // Billing Address
      address: addressController.text.trim(),
      city: cityController.text.trim(),
      district: districtController.text.trim(),
      state: selectedState,
      stateCode: stateCode,
      pincode: pincodeController.text.trim(),

      // Shipping Address
      isShippingSameAsBilling: isShippingSameAsBilling,

      shippingAddress: isShippingSameAsBilling
          ? addressController.text.trim()
          : shippingAddressController.text.trim(),

      shippingCity: isShippingSameAsBilling
          ? cityController.text.trim()
          : shippingCityController.text.trim(),

      shippingDistrict: isShippingSameAsBilling
          ? districtController.text.trim()
          : shippingDistrictController.text.trim(),

      shippingState: effectiveShippingState,
      shippingStateCode: shippingStateCode,

      shippingPincode: isShippingSameAsBilling
          ? pincodeController.text.trim()
          : shippingPincodeController.text.trim(),

      // GST Details
      isGstRegistered: isGstRegistered,
      gstin: isGstRegistered
          ? gstinController.text.trim().toUpperCase()
          : 'URP',

      placeOfSupply: effectiveShippingState,
    );

    if (!mounted) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InvoiceDetailsScreen(
          customer: customer,
          invoiceSummary: widget.invoiceSummary,
        ),
      ),
    );

    if (!mounted || result == null) {
      return;
    }

    // Handle returned result if required.
  }

  // --------------------------------------------------
  // DISPOSE CONTROLLERS
  // --------------------------------------------------

  @override
  void dispose() {
    nameController.dispose();
    mobileController.dispose();

    addressController.dispose();
    cityController.dispose();
    districtController.dispose();
    pincodeController.dispose();

    shippingAddressController.dispose();
    shippingCityController.dispose();
    shippingDistrictController.dispose();
    shippingPincodeController.dispose();

    gstinController.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // MAIN UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      appBar: AppBar(
        title: const Text(
          'CUSTOMER DETAILS',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        backgroundColor: const Color(0xFF0B2C5D),
        foregroundColor: Colors.white,
      ),

      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const SizedBox(height: 10),

                const Center(
                  child: Text(
                    'Invoice Creation - Step 4 of 6',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                const LinearProgressIndicator(
                  value: 4 / 6,
                  color: Color(0xFF16A36A),
                ),

                const SizedBox(height: 24),

                // CUSTOMER INFORMATION
                CustomerInfoSection(
                  customerType: customerType,
                  onTypeChanged: (value) {
                    if (value != null) {
                      setState(() {
                        customerType = value;
                      });
                    }
                  },
                  nameController: nameController,
                  mobileController: mobileController,
                ),

                const SizedBox(height: 28),

                // BILLING + SHIPPING ADDRESS
                BillingAddressSection(
                  // Billing Address
                  addressController: addressController,
                  cityController: cityController,
                  districtController: districtController,
                  pincodeController: pincodeController,
                  selectedState: selectedState,

                  // Shipping Address
                  shippingAddressController:
                  shippingAddressController,
                  shippingCityController: shippingCityController,
                  shippingDistrictController:
                  shippingDistrictController,
                  shippingPincodeController:
                  shippingPincodeController,

                  shippingState: shippingState,

                  onShippingStateChanged: (value) {
                    if (value != null) {
                      setState(() {
                        shippingState = value;
                      });
                    }
                  },

                  // Same Address Toggle
                  isShippingSameAsBilling:
                  isShippingSameAsBilling,

                  onShippingSameAsBillingChanged: (value) {
                    setState(() {
                      isShippingSameAsBilling = value;

                      if (value) {
                        shippingState = selectedState;
                      }
                    });
                  },
                ),

                const SizedBox(height: 28),

                // GST INFORMATION
                GstInformationSection(
                  isGstRegistered: isGstRegistered,
                  onRegistrationChanged: (value) {
                    setState(() {
                      isGstRegistered = value;

                      if (!value) {
                        gstinController.clear();
                      }
                    });
                  },
                  gstinController: gstinController,
                  stateCode: stateCodeForSelectedState,
                ),

                const SizedBox(height: 30),

                // SAVE & CONTINUE BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: continueToNextScreen,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B2C5D),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save & Continue',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // BILLING STATE CODE
  // --------------------------------------------------

  String get stateCodeForSelectedState {
    return IndianStates.getCode(selectedState) ?? '';
  }
}
