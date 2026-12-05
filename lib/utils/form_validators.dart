
class FormValidators {
  static String? requiredField(
      String? value,
      String fieldName,
      ) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $fieldName';
    }
    return null;
  }

  static String? mobile(String? value) {
    if (value == null ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(value.trim())) {
      return 'Enter valid 10 digit mobile number';
    }
    return null;
  }

  static String? pincode(String? value) {
    if (value == null ||
        !RegExp(r'^\d{6}$').hasMatch(value.trim())) {
      return 'Enter valid 6 digit PIN code';
    }
    return null;
  }

  static String? gstin(
      String? value,
      String stateCode,
      ) {
    final gstin = value?.trim().toUpperCase() ?? '';

    final pattern =
        r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$';

    if (!RegExp(pattern).hasMatch(gstin)) {
      return 'Enter valid GSTIN format';
    }

    if (gstin.substring(0, 2) != stateCode) {
      return 'GSTIN state code does not match selected state';
    }

    return null;
  }
}
