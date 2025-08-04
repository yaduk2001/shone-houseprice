import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'dart:math';
import 'package:lottie/lottie.dart';

class PredictionPage extends StatefulWidget {
  const PredictionPage({super.key});

  @override
  State<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends State<PredictionPage> with SingleTickerProviderStateMixin {
  static const String MODEL_PATH = 'assets/house_price_model.tflite';

  String? selectedLocation;
  String? selectedPropertyType;
  int? selectedBedrooms;
  double propertySize = 0.0;
  double propertyAge = 0.0;
  String? selectedCondition;

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> analyzePrediction() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Lottie.network(
                    'https://assets3.lottiefiles.com/packages/lf20_p8bfn5to.json',
                    height: 100,
                    width: 100,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Calculating...',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Prepare input data for ML model
      Map<String, dynamic> inputData = {
        'location': selectedLocation,
        'property_type': selectedPropertyType,
        'bedrooms': selectedBedrooms,
        'property_size': propertySize,
        'property_age': propertyAge,
        'condition': selectedCondition,
      };

      // Simulate ML processing (replace with actual ML model later)
      await Future.delayed(const Duration(seconds: 2));
      double predictedPrice = await _calculatePrediction(inputData);

      // Remove loading dialog
      Navigator.pop(context);

      // Show prediction result
      _showPredictionResult(predictedPrice, inputData);
    } catch (e) {
      Navigator.pop(context); // Remove loading dialog
      _showErrorDialog('Failed to analyze: ${e.toString()}');
    }
  }

  Future<double> _calculatePrediction(Map<String, dynamic> inputData) async {
    try {
      // Try to load and use the ML model first
      final interpreter = await Interpreter.fromAsset('assets/house_price_model.tflite');
      
      // Prepare input data (normalize if needed)
      var input = [
        [
          _getLocationIndex(inputData['location']).toDouble(),
          _getPropertyTypeIndex(inputData['property_type']).toDouble(),
          double.parse(inputData['bedrooms'].toString()),
          inputData['property_size'].toDouble() / 10000.0, // Normalize size
          inputData['property_age'].toDouble() / 100.0,    // Normalize age
          _getConditionIndex(inputData['condition']).toDouble(),
        ]
      ];

      // Prepare output buffer
      var output = List.filled(1, 0).reshape([1, 1]);

      // Run inference
      interpreter.run(input, output);

      // Close the interpreter
      interpreter.close();

      // Scale the output back if needed
      double predictedPrice = output[0][0];
      
      // If your model outputs normalized values, scale them back
      // predictedPrice *= 10000000; // Adjust scaling factor based on your model

      return predictedPrice;
    } catch (e) {
      print('ML model failed to load: $e');
      print('Falling back to mock prediction...');
      
      // Mock prediction logic
      double basePrice = 2000000.0; // Base price of ₹20,00,000
      
      // Location multipliers
      Map<String, double> locationMultiplier = {
        'Urban': 1.5,
        'Suburban': 1.2,
        'Rural': 1.0,
        'City Center': 2.0,
        'Waterfront': 2.5,
      };

      // Property type multipliers
      Map<String, double> typeMultiplier = {
        'Apartment': 1.0,
        'Independent House': 1.3,
        'Villa': 1.8,
        'Townhouse': 1.4,
      };

      // Condition multipliers
      Map<String, double> conditionMultiplier = {
        'Excellent': 1.3,
        'Good': 1.1,
        'Fair': 0.9,
        'Needs Renovation': 0.7,
      };

      // Calculate mock price
      double price = basePrice;
      price *= locationMultiplier[inputData['location']] ?? 1.0;
      price *= typeMultiplier[inputData['property_type']] ?? 1.0;
      price *= (inputData['property_size'] / 1000);
      price *= (1 - (inputData['property_age'] * 0.01));
      price *= conditionMultiplier[inputData['condition']] ?? 1.0;
      price *= (inputData['bedrooms'] * 0.2 + 1);

      // Add some randomness (±10%)
      final random = Random();
      price *= 0.9 + (random.nextDouble() * 0.2);

      return price;
    }
  }

  // Helper methods for encoding categorical variables
  int _getLocationIndex(String location) {
    final locations = {
      'Urban': 0,
      'Suburban': 1,
      'Rural': 2,
      'City Center': 3,
      'Waterfront': 4,
    };
    return locations[location] ?? 0;
  }

  int _getPropertyTypeIndex(String propertyType) {
    final types = {
      'Apartment': 0,
      'Independent House': 1,
      'Villa': 2,
      'Townhouse': 3,
    };
    return types[propertyType] ?? 0;
  }

  int _getConditionIndex(String condition) {
    final conditions = {
      'Excellent': 3,
      'Good': 2,
      'Fair': 1,
      'Needs Renovation': 0,
    };
    return conditions[condition] ?? 0;
  }

  void _showPredictionResult(double price, Map<String, dynamic> details) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.home,
                size: 40,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Price Prediction',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Estimated Price',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '₹${price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Property Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Location'),
                  Text('${details['location']}'),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Type'),
                  Text('${details['property_type']}'),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Size'),
                  Text('${details['property_size']} sq ft'),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Bedrooms'),
                  Text('${details['bedrooms']}'),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Age'),
                  Text('${details['property_age']} years'),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Condition'),
                  Text('${details['condition']}'),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: Add save functionality
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AnimatedTextKit(
          animatedTexts: [
            TypewriterAnimatedText(
              'House Price Prediction',
              textStyle: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              speed: const Duration(milliseconds: 100),
            ),
          ],
          totalRepeatCount: 1,
        ),
        backgroundColor: Colors.blue,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade100,
              Colors.white,
            ],
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Add Lottie animation at the top
                  Lottie.network(
                    'https://assets5.lottiefiles.com/packages/lf20_UgZWvP.json', // House animation
                    height: 200,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 20),

                  // Location Dropdown with animation
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      value: selectedLocation,
                      decoration: InputDecoration(
                        labelText: 'Location',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: ['Urban', 'Suburban', 'Rural', 'City Center', 'Waterfront']
                          .map((location) => DropdownMenuItem(
                                value: location,
                                child: Text(location),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedLocation = value;
                        });
                      },
                    ),
                  ),

                  // Property Type Dropdown (similar styling)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      value: selectedPropertyType,
                      decoration: const InputDecoration(
                        labelText: 'Property Type',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Apartment', 'Independent House', 'Villa', 'Townhouse']
                          .map((type) => DropdownMenuItem(
                                value: type,
                                child: Text(type),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedPropertyType = value;
                        });
                      },
                    ),
                  ),

                  // Bedrooms Dropdown (similar styling)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<int>(
                      value: selectedBedrooms,
                      decoration: const InputDecoration(
                        labelText: 'Number of Bedrooms',
                        border: OutlineInputBorder(),
                      ),
                      items: [1, 2, 3, 4, 5, 6]
                          .map((bedrooms) => DropdownMenuItem(
                                value: bedrooms,
                                child: Text(bedrooms.toString()),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedBedrooms = value;
                        });
                      },
                    ),
                  ),

                  // Property Size Slider (similar styling)
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text(
                            'Property Size (sq ft): ${propertySize.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: Colors.blue,
                              thumbColor: Colors.blue,
                              overlayColor: Colors.blue.withOpacity(0.2),
                            ),
                            child: Slider(
                              value: propertySize,
                              min: 0,
                              max: 10000,
                              divisions: 100,
                              label: propertySize.round().toString(),
                              onChanged: (value) {
                                setState(() {
                                  propertySize = value;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Property Age Slider (similar styling)
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text(
                            'Property Age (years): ${propertyAge.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: Colors.blue,
                              thumbColor: Colors.blue,
                              overlayColor: Colors.blue.withOpacity(0.2),
                            ),
                            child: Slider(
                              value: propertyAge,
                              min: 0,
                              max: 100,
                              divisions: 100,
                              label: propertyAge.round().toString(),
                              onChanged: (value) {
                                setState(() {
                                  propertyAge = value;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Condition Dropdown (similar styling)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      value: selectedCondition,
                      decoration: const InputDecoration(
                        labelText: 'Property Condition',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Excellent', 'Good', 'Fair', 'Needs Renovation']
                          .map((condition) => DropdownMenuItem(
                                value: condition,
                                child: Text(condition),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedCondition = value;
                        });
                      },
                    ),
                  ),

                  // Animated Predict Button
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () {
                        if (selectedLocation != null &&
                            selectedPropertyType != null &&
                            selectedBedrooms != null &&
                            selectedCondition != null) {
                          analyzePrediction();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill in all fields'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        elevation: 5,
                      ),
                      child: const Text(
                        'Predict Price',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
} 