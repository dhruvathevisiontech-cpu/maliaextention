class AddressSuggestion {
  final String address;
  final String city;
  final String state;
  final String stateCode;
  final String zipCode;
  final String country;

  // Google Places fields
  final String? placeId;
  final String secondaryText;

  AddressSuggestion({
    required this.address,
    required this.city,
    required this.state,
    required this.stateCode,
    required this.zipCode,
    required this.country,
    this.placeId,
    this.secondaryText = '',
  });
}
