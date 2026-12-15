import 'api_client.dart';

// house and onboarding endpoints
class HousesApi {
  HousesApi(this._client);

  final ApiClient _client;

  // get my houses
  Future<List<Map<String, dynamic>>> mine() => _client.getList('/houses/mine');

  // create a new house
  Future<Map<String, dynamic>> create({
    required String name,
    String address = '',
    String landlordName = '',
    String landlordPhone = '',
  }) {
    // send house details
    return _client.post('/houses', body: <String, dynamic>{
      'name': name,
      'address': address,
      'landlordName': landlordName,
      'landlordPhone': landlordPhone,
    });
  }

  // join house with invite code
  Future<Map<String, dynamic>> join(String inviteCode) {
    return _client.post('/houses/join', body: <String, dynamic>{
      'inviteCode': inviteCode.toUpperCase(),
    });
  }
}
