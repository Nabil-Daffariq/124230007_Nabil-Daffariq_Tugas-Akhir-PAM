import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyService {
  final String apiKey = "5578d9f03ad0d590314db621";
  final String baseUrl = "https://v6.exchangerate-api.com/v6/";

  Future<double> convertCurrency(
      String fromCurrency, String toCurrency, double amount) async {
    final String requestUrl = "$baseUrl$apiKey/latest/$fromCurrency";

    try {
      final response = await http.get(Uri.parse(requestUrl));

      if (response.statusCode == 200) {
        final decodedResponse = jsonDecode(response.body);
        if (decodedResponse['result'] == 'success') {
          final double exchangeRate =
              decodedResponse['conversion_rates'][toCurrency].toDouble();
          return amount * exchangeRate;
        } else {
          throw Exception('Gagal mendapatkan nilai tukar dari API.');
        }
      } else {
        throw Exception('Gagal memuat nilai tukar.');
      }
    } catch (e) {
      print(e);
      throw Exception('Gagal terhubung ke layanan konversi mata uang.');
    }
  }
}
