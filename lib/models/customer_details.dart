
class CustomerDetails {
  final String customerType;
  final String name;
  final String mobile;

  // Billing Address
  final String address;
  final String city;
  final String district;
  final String state;
  final String stateCode;
  final String pincode;

  // Shipping Address
  final bool isShippingSameAsBilling;
  final String shippingAddress;
  final String shippingCity;
  final String shippingDistrict;
  final String shippingState;
  final String shippingStateCode;
  final String shippingPincode;

  final bool isGstRegistered;
  final String gstin;
  final String placeOfSupply;

  const CustomerDetails({
    required this.customerType,
    required this.name,
    required this.mobile,

    // Billing Address
    required this.address,
    required this.city,
    required this.district,
    required this.state,
    required this.stateCode,
    required this.pincode,

    // Shipping Address
    this.isShippingSameAsBilling = true,
    this.shippingAddress = '',
    this.shippingCity = '',
    this.shippingDistrict = '',
    this.shippingState = '',
    this.shippingStateCode = '',
    this.shippingPincode = '',

    required this.isGstRegistered,
    required this.gstin,
    required this.placeOfSupply,
  });

  Map<String, dynamic> toMap() {
    return {
      'customerType': customerType,
      'name': name,
      'mobile': mobile,

      // Billing Address
      'address': address,
      'city': city,
      'district': district,
      'state': state,
      'stateCode': stateCode,
      'pincode': pincode,

      // Shipping Address
      'isShippingSameAsBilling': isShippingSameAsBilling,
      'shippingAddress': shippingAddress,
      'shippingCity': shippingCity,
      'shippingDistrict': shippingDistrict,
      'shippingState': shippingState,
      'shippingStateCode': shippingStateCode,
      'shippingPincode': shippingPincode,

      'isGstRegistered': isGstRegistered,
      'gstin': gstin,
      'placeOfSupply': placeOfSupply,
    };
  }

  factory CustomerDetails.fromMap(
      Map<String, dynamic> map,
      ) {
    return CustomerDetails(
      customerType: map['customerType'] ?? '',
      name: map['name'] ?? '',
      mobile: map['mobile'] ?? '',

      // Billing Address
      address: map['address'] ?? '',
      city: map['city'] ?? '',
      district: map['district'] ?? '',
      state: map['state'] ?? '',
      stateCode: map['stateCode'] ?? '',
      pincode: map['pincode'] ?? '',

      // Shipping Address
      isShippingSameAsBilling:
      map['isShippingSameAsBilling'] ?? true,

      shippingAddress:
      map['shippingAddress'] ?? map['address'] ?? '',

      shippingCity:
      map['shippingCity'] ?? map['city'] ?? '',

      shippingDistrict:
      map['shippingDistrict'] ?? map['district'] ?? '',

      shippingState:
      map['shippingState'] ?? map['state'] ?? '',

      shippingStateCode:
      map['shippingStateCode'] ?? map['stateCode'] ?? '',

      shippingPincode:
      map['shippingPincode'] ?? map['pincode'] ?? '',

      isGstRegistered: map['isGstRegistered'] ?? false,
      gstin: map['gstin'] ?? '',
      placeOfSupply: map['placeOfSupply'] ??
          map['shippingState'] ??
          map['state'] ??
          '',
    );
  }
}
