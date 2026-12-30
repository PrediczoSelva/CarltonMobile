class CruiseGuestPassenger {
  const CruiseGuestPassenger({
    this.title = 'Mr',
    this.firstName = '',
    this.lastName = '',
    this.dateOfBirth = '',
    this.gender = 'M',
    this.nationality = 'United Kingdom',
    this.passportNumber = '',
    this.passportExpiry = '',
  });

  final String title;
  final String firstName;
  final String lastName;
  final String dateOfBirth;
  final String gender;
  final String nationality;
  final String passportNumber;
  final String passportExpiry;

  Map<String, dynamic> toJson() => {
        'title': title,
        'firstName': firstName,
        'lastName': lastName,
        'dateOfBirth': dateOfBirth,
        'gender': gender,
        'nationality': nationality,
        'passportNumber': passportNumber,
        'passportExpiry': passportExpiry,
      };
}

class CruiseGuestDetails {
  const CruiseGuestDetails({
    this.leadTitle = 'Mr',
    this.leadFirstName = '',
    this.leadLastName = '',
    this.email = '',
    this.phone = '',
    this.phoneCountry = '',
    this.passportNumber = '',
    this.passportExpiry = '',
    this.country = 'United Kingdom',
    this.address = '',
    this.city = '',
    this.postalCode = '',
    this.additionalGuests = const [],
    this.specialRequests = '',
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.diningSeating = 'anytime',
    this.bedConfiguration = 'queen',
  });

  final String leadTitle;
  final String leadFirstName;
  final String leadLastName;
  final String email;
  final String phone;
  final String phoneCountry;
  final String passportNumber;
  final String passportExpiry;
  final String country;
  final String address;
  final String city;
  final String postalCode;
  final List<CruiseGuestPassenger> additionalGuests;
  final String specialRequests;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String diningSeating;
  final String bedConfiguration;

  CruiseGuestDetails copyWith({
    String? leadTitle,
    String? leadFirstName,
    String? leadLastName,
    String? email,
    String? phone,
    String? phoneCountry,
    String? passportNumber,
    String? passportExpiry,
    String? country,
    String? address,
    String? city,
    String? postalCode,
    List<CruiseGuestPassenger>? additionalGuests,
    String? specialRequests,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? diningSeating,
    String? bedConfiguration,
  }) =>
      CruiseGuestDetails(
        leadTitle: leadTitle ?? this.leadTitle,
        leadFirstName: leadFirstName ?? this.leadFirstName,
        leadLastName: leadLastName ?? this.leadLastName,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        phoneCountry: phoneCountry ?? this.phoneCountry,
        passportNumber: passportNumber ?? this.passportNumber,
        passportExpiry: passportExpiry ?? this.passportExpiry,
        country: country ?? this.country,
        address: address ?? this.address,
        city: city ?? this.city,
        postalCode: postalCode ?? this.postalCode,
        additionalGuests: additionalGuests ?? this.additionalGuests,
        specialRequests: specialRequests ?? this.specialRequests,
        emergencyContactName:
            emergencyContactName ?? this.emergencyContactName,
        emergencyContactPhone:
            emergencyContactPhone ?? this.emergencyContactPhone,
        diningSeating: diningSeating ?? this.diningSeating,
        bedConfiguration: bedConfiguration ?? this.bedConfiguration,
      );

  Map<String, dynamic> toJson() => {
        'leadTitle': leadTitle,
        'leadFirstName': leadFirstName,
        'leadLastName': leadLastName,
        'email': email,
        'phone': phone,
        'phoneCountry': phoneCountry,
        'passportNumber': passportNumber,
        'passportExpiry': passportExpiry,
        'country': country,
        'address': address,
        'city': city,
        'postalCode': postalCode,
        'additionalGuests':
            additionalGuests.map((guest) => guest.toJson()).toList(),
        'specialRequests': specialRequests,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'diningSeating': diningSeating,
        'bedConfiguration': bedConfiguration,
      };
}
