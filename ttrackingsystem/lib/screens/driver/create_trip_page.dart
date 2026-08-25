// lib/screens/driver/create_trip_page.dart
import 'package:flutter/material.dart';
import '../../config/config_api.dart';

class CreateTripPage extends StatefulWidget {
  const CreateTripPage({super.key});

  @override
  State<CreateTripPage> createState() => _CreateTripPageState();
}

class _CreateTripPageState extends State<CreateTripPage> {
  final _formKey = GlobalKey<FormState>();
  final Trips _tripsApi = Trips();

  final TextEditingController _startLocationController =
      TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  // Dynamic list of text controllers for each stop
  final List<TextEditingController> _stopControllers = [
    TextEditingController(), // Starts with Stop 1
  ];

  bool _isSubmitting = false;

  @override
  void dispose() {
    _startLocationController.dispose();
    _remarksController.dispose();
    for (var controller in _stopControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addNextDestination() {
    setState(() {
      _stopControllers.add(TextEditingController());
    });
  }

  void _removeDestination(int index) {
    if (_stopControllers.length > 1) {
      setState(() {
        _stopControllers[index].dispose();
        _stopControllers.removeAt(index);
      });
    }
  }

  Future<void> _handleSubmitTrip() async {
    if (!_formKey.currentState!.validate()) return;

    // Collect all entered destination location names
    final List<String> destinations = _stopControllers
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    if (destinations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter at least one destination.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final success = await _tripsApi.createMultiStopTrip(
      startLocation: _startLocationController.text.trim(),
      destinations: destinations,
      remarks: _remarksController.text.trim(),
    );

    setState(() => _isSubmitting = false);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Trip with ${destinations.length} destination(s) submitted to Approver!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to submit trip. Please check your connection.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final int totalStops = _stopControllers.length;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('Create Multi-Stop Trip'),
        backgroundColor: Colors.amber.shade800,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. REAL-TIME ROUTE TIMELINE PREVIEW
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.amber.shade800.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'ROUTE TIMELINE',
                            style: TextStyle(
                              color: Colors.amberAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            '$totalStops Destination${totalStops > 1 ? 's' : ''}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _startLocationController.text.isEmpty
                                ? 'Start Location'
                                : _startLocationController.text,
                            style: const TextStyle(
                              color: Colors.blueAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          for (int i = 0; i < _stopControllers.length; i++) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                Icons.arrow_forward,
                                size: 14,
                                color: Colors.white38,
                              ),
                            ),
                            Text(
                              _stopControllers[i].text.isEmpty
                                  ? 'Stop ${i + 1}'
                                  : _stopControllers[i].text,
                              style: TextStyle(
                                color: (i == _stopControllers.length - 1)
                                    ? Colors.redAccent
                                    : Colors.amberAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 2. START LOCATION (ORIGIN) INPUT FIELD
                TextFormField(
                  controller: _startLocationController,
                  style: const TextStyle(color: Colors.white),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Start Location (Origin) *',
                    labelStyle: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                    hintText: 'e.g. Tinkune, Kathmandu',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.trip_origin,
                      color: Colors.blueAccent,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.blueAccent,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Please enter a start location'
                      : null,
                ),

                const SizedBox(height: 24),

                // 3. DYNAMIC STOPS LIST (DIRECT TEXT FIELDS)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Destinations & Stops',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Total: $totalStops',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _stopControllers.length,
                  itemBuilder: (context, index) {
                    final bool isFinal = index == _stopControllers.length - 1;
                    final String stopLabel =
                        isFinal && _stopControllers.length > 1
                        ? 'Stop ${index + 1} (Final Destination) *'
                        : 'Stop ${index + 1} Destination *';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isFinal
                              ? Colors.redAccent.withValues(alpha: 0.5)
                              : Colors.white12,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isFinal ? Icons.location_on : Icons.location_city,
                            color: isFinal ? Colors.redAccent : Colors.amber,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _stopControllers[index],
                              style: const TextStyle(color: Colors.white),
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: stopLabel,
                                labelStyle: TextStyle(
                                  color: isFinal
                                      ? Colors.redAccent.shade100
                                      : Colors.amber.shade200,
                                  fontSize: 13,
                                ),
                                hintText: 'Enter stop location name',
                                hintStyle: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 13,
                                ),
                                filled: true,
                                fillColor: const Color(0xFF0F172A),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Please enter this stop name'
                                  : null,
                            ),
                          ),
                          if (_stopControllers.length > 1)
                            IconButton(
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: Colors.redAccent,
                              ),
                              tooltip: 'Remove stop',
                              onPressed: () => _removeDestination(index),
                            ),
                        ],
                      ),
                    );
                  },
                ),

                // 4. "+" ADD NEXT DESTINATION BUTTON
                OutlinedButton.icon(
                  onPressed: _addNextDestination,
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.amber,
                  ),
                  label: const Text(
                    '+ Add Next Destination / Stop',
                    style: TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.amber.shade800, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // 5. REMARKS
                TextFormField(
                  controller: _remarksController,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Remarks / Notes',
                    labelStyle: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                    hintText: 'e.g. 1st trip / Morning dispatch',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 6. SAVE & SUBMIT BUTTON
                ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _handleSubmitTrip,
                  icon: const Icon(Icons.send),
                  label: Text(
                    'Save & Submit Final Trip ($totalStops Destination${totalStops > 1 ? 's' : ''})',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
