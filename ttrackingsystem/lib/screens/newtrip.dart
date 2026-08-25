import 'package:flutter/material.dart';
import '../config/config_api.dart';

class NewTripPage extends StatefulWidget {
  const NewTripPage({super.key});

  @override
  State<NewTripPage> createState() => _NewTripPageState();
}

class _NewTripPageState extends State<NewTripPage> {
  final Trips triplist = Trips();

  // Controllers for input fields
  final TextEditingController _startLocationController =
      TextEditingController();
  // final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  dynamic _selectedDestinationId;
  List _locationsList = [];

  late Future<List> _tripsFuture;

  // 1. ADD THIS LINE HERE:
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tripsFuture = triplist.getTrips();

    // ADD THIS TO FETCH LOCATIONS ON LOAD:
    triplist.getLocations().then((data) {
      setState(() {
        _locationsList = data;
      });
    });
  }

  @override
  void dispose() {
    _startLocationController.dispose();
    // _destinationController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  // 2. REPLACE YOUR OLD _handleCreateTrip() ENTIRELY WITH THIS:
  Future<void> _handleCreateTrip() async {
    final startLocation = _startLocationController.text.trim();
    // final destination = _destinationController.text.trim();
    final remarks = _remarksController.text.trim();

    // CHANGE VALIDATION TO CHECK _selectedDestinationId:
    if (startLocation.isEmpty || _selectedDestinationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final success = await triplist.createTrip(
        startLocation: startLocation,
        destination: _selectedDestinationId.toString(),
        remarks: remarks,
      );

      if (!mounted) return;

      if (success) {
        _startLocationController.clear();
        // _destinationController.clear();
        _remarksController.clear();

        // Refresh the trip list
        setState(() {
          _selectedDestinationId = null;
          _tripsFuture = triplist.getTrips();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip created successfully!')),
        );
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to create trip')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New Trip')),
      body: Column(
        children: [
          // --- CREATE TRIP INPUT FORM ---
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _startLocationController,
                  decoration: const InputDecoration(
                    labelText: 'Start Location',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                // REPLACE TextField(controller: _destinationController, ...) WITH:
                DropdownButtonFormField<int>(
                  // Safely check if the selected ID actually exists in the fetched list
                  initialValue:
                      _locationsList.any(
                        (item) => item['id'] == _selectedDestinationId,
                      )
                      ? _selectedDestinationId
                      : null,
                  hint: const Text('Select Destination'),
                  items: _locationsList.map<DropdownMenuItem<int>>((location) {
                    // Ensure ID is an integer
                    final int? id = location['id'] is int
                        ? location['id']
                        : int.tryParse(location['id']?.toString() ?? '');

                    final String displayName =
                        (location['name'] ??
                                location['location_name'] ??
                                'Unknown')
                            .toString();

                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(displayName),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedDestinationId = val;
                    });
                  },
                  validator: (value) =>
                      value == null ? 'Please select a destination' : null,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _remarksController,
                  decoration: const InputDecoration(
                    labelText: 'Remarks',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleCreateTrip,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Add Trip'),
                ),
              ],
            ),
          ),
          const Divider(thickness: 1),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Trips List',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          // --- EXISTING TRIP LIST ---
          Expanded(
            child: FutureBuilder<List>(
              future: _tripsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  final trips = snapshot.data!;
                  return ListView.builder(
                    itemCount: trips.length,
                    itemBuilder: (context, i) {
                      final item = trips[i];

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(
                            '${item['start location'] ?? item['start_location'] ?? 'No start location'}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            // Reads name from the nested map
                            '${item['add_destination'] is Map ? item['add_destination']['name'] : (item['add_destination'] ?? 'No destination')}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          trailing: Text('${item['remarks'] ?? ''}'),
                        ),
                      );
                    },
                  );
                } else {
                  return const Center(child: Text('No Data Found'));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
