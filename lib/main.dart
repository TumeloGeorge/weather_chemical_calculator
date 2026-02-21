import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const AgriWeatherApp());
}

class AgriWeatherApp extends StatelessWidget {
  const AgriWeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agri Weather & Calculator',
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: const Color(0xFFF5F9F5),
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? weatherData;
  bool isLoadingWeather = false;
  String selectedChemical = '';
  double tankVolume = 0;
  double areaSize = 0;
  String dosageRatio = '';
  double calculatedAmount = 0;
  List<Map<String, dynamic>> chemicals = [];
  bool isLoadingChemicals = false;

  final TextEditingController chemicalController = TextEditingController();
  final TextEditingController tankController = TextEditingController();
  final TextEditingController areaController = TextEditingController();
  final TextEditingController dosageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadWeatherData();
    loadChemicals();
  }

  Future<void> loadWeatherData() async {
    setState(() => isLoadingWeather = true);

    // Try to load cached data first
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('weather_data');
    final cacheTime = prefs.getInt('weather_cache_time') ?? 0;
    final currentTime = DateTime.now().millisecondsSinceEpoch;

    // Use cache if less than 30 minutes old
    if (cachedData != null && (currentTime - cacheTime) < 1800000) {
      setState(() {
        weatherData = json.decode(cachedData);
        isLoadingWeather = false;
      });
      return;
    }

    // Fetch fresh data
    try {
      
      // First test if the ngrok tunnel is working
      try {
        final testResponse = await http
            .get(
              Uri.parse(
                'https://unfragile-nathaly-croakily.ngrok-free.dev/api/test',
              ),
              headers: {
                'ngrok-skip-browser-warning': 'true',
                'User-Agent': 'Flutter-App',
              },
            )
            .timeout(const Duration(seconds: 5));
      } catch (testError) {
        throw Exception('Ngrok tunnel is not accessible');
      }

      final response = await http
          .get(
            Uri.parse(
              'https://unfragile-nathaly-croakily.ngrok-free.dev/api/weather/location?q=Mochudi',
            ),
            headers: {
              'ngrok-skip-browser-warning': 'true',
              'User-Agent': 'Flutter-App',
              'Accept': 'application/json',
            },
          )
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () {
              print('❌ Request timeout after 20 seconds');
              throw Exception('Request timeout');
            },
          );

      

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        await prefs.setString('weather_data', response.body);
        await prefs.setInt('weather_cache_time', currentTime);

        setState(() {
          weatherData = data;
          isLoadingWeather = false;
        });
      } else {
        // If fetch fails, use cached data even if old
        if (cachedData != null) {
          setState(() {
            weatherData = json.decode(cachedData);
            isLoadingWeather = false;
          });
        } else {
          setState(() => isLoadingWeather = false);
        }
      }
    } catch (e) {
      
      // If fetch fails, use cached data even if old
      if (cachedData != null) {
        setState(() {
          weatherData = json.decode(cachedData);
          isLoadingWeather = false;
        });
      } else {
        setState(() => isLoadingWeather = false);
      }
    }
  }

  Future<void> loadChemicals() async {
    setState(() => isLoadingChemicals = true);

    try {
      final response = await http.get(
        Uri.parse('http://your-backend-url/api/chemicals'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          chemicals = data.cast<Map<String, dynamic>>();
          isLoadingChemicals = false;
        });
      }
    } catch (e) {
      setState(() => isLoadingChemicals = false);
    }
  }

  Future<void> searchChemical(String query) async {
    if (query.isEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('http://your-backend-url/api/chemicals/search?q=$query'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data != null) {
          setState(() {
            selectedChemical = data['name'];
            dosageRatio = data['dosage_ratio'];
            dosageController.text = dosageRatio;
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chemical not found')));
    }
  }

  void calculateDosage() {
    if (dosageRatio.isEmpty || tankVolume <= 0) return;

    // Parse dosage ratio (e.g., "50ml/100l")
    final parts = dosageRatio.split('/');
    if (parts.length != 2) return;

    final numerator =
        double.tryParse(parts[0].replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    final denominator =
        double.tryParse(parts[1].replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

    if (denominator > 0) {
      final ratio = numerator / denominator;
      setState(() {
        calculatedAmount = ratio * tankVolume;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.agriculture, size: 48, color: Colors.white),
                    SizedBox(height: 8),
                    Text(
                      'Agri Assistant',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Weather Card
              _buildWeatherCard(),

              const SizedBox(height: 20),

              // Chemical Calculator Card
              _buildCalculatorCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: isLoadingWeather
          ? const Center(child: CircularProgressIndicator())
          : weatherData == null
          ? const Text('Unable to load weather data')
          : Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Current Weather',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Color(0xFF4CAF50)),
                      onPressed: loadWeatherData,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: _weatherItem(
                        Icons.thermostat,
                        '${weatherData!['temperature']}°C',
                        'Temperature',
                      ),
                    ),
                    Expanded(
                      child: _weatherItem(
                        Icons.water_drop,
                        '${weatherData!['humidity']}%',
                        'Humidity',
                      ),
                    ),
                    Expanded(
                      child: _weatherItem(
                        Icons.air,
                        '${weatherData!['wind_speed']} m/s',
                        'Wind',
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _weatherItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 32, color: const Color(0xFF4CAF50)),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildCalculatorCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Chemical Dose Calculator',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E7D32),
            ),
          ),
          const SizedBox(height: 20),

          // Chemical Search
          TextField(
            controller: chemicalController,
            decoration: InputDecoration(
              labelText: 'Search Chemical',
              prefixIcon: const Icon(Icons.search, color: Color(0xFF4CAF50)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              filled: true,
              fillColor: const Color(0xFFF5F9F5),
            ),
            onSubmitted: searchChemical,
          ),

          const SizedBox(height: 16),

          // Tank Volume
          TextField(
            controller: tankController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Tank Volume (liters)',
              prefixIcon: const Icon(Icons.water, color: Color(0xFF4CAF50)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              filled: true,
              fillColor: const Color(0xFFF5F9F5),
            ),
            onChanged: (value) {
              setState(() {
                tankVolume = double.tryParse(value) ?? 0;
              });
            },
          ),

          const SizedBox(height: 16),

          // Dosage Ratio
          TextField(
            controller: dosageController,
            decoration: InputDecoration(
              labelText: 'Dosage Ratio (e.g., 50ml/100l)',
              prefixIcon: const Icon(Icons.science, color: Color(0xFF4CAF50)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              filled: true,
              fillColor: const Color(0xFFF5F9F5),
            ),
            onChanged: (value) {
              setState(() {
                dosageRatio = value;
              });
            },
          ),

          const SizedBox(height: 20),

          // Calculate Button
          ElevatedButton(
            onPressed: calculateDosage,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: const Text(
              'Calculate',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),

          if (calculatedAmount > 0) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  const Text(
                    'Required Amount',
                    style: TextStyle(fontSize: 14, color: Color(0xFF2E7D32)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${calculatedAmount.toStringAsFixed(2)} ml',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
