// lib/screens/driver/view_trips_page.dart
import 'package:flutter/material.dart';
import '../../config/config_api.dart';
import 'create_trip_page.dart';

class ViewTripsPage extends StatefulWidget {
  const ViewTripsPage({super.key});

  @override
  State<ViewTripsPage> createState() => _ViewTripsPageState();
}

class _ViewTripsPageState extends State<ViewTripsPage> {
  final Trips _tripsApi = Trips();
  late Future<List<dynamic>> _tripsFuture;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  void _loadTrips() {
    setState(() {
      _tripsFuture = _tripsApi.getTrips();
    });
  }

  Future<void> _handleDeleteTrip(int tripId) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Delete Mistaken Trip',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete Trip #$tripId? This cannot be undone.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Trip'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final success = await _tripsApi.deleteTrip(tripId);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🗑️ Trip #$tripId deleted successfully.'),
          backgroundColor: Colors.orange,
        ),
      );
      _loadTrips();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete trip.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('My Trip Route Logs'),
        backgroundColor: Colors.amber.shade800,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadTrips),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.amber.shade800,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_road),
        label: const Text('New Trip'),
        onPressed: () async {
          final res = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateTripPage()),
          );
          if (res == true) _loadTrips();
        },
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _tripsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.amber),
            );
          }

          final trips = snapshot.data ?? [];
          if (trips.isEmpty) {
            return const Center(
              child: Text(
                'No trips found. Tap "+ New Trip" to create.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: trips.length,
            itemBuilder: (context, index) {
              final trip = trips[index];
              final int tripId = trip['id'];
              final String status = (trip['status'] ?? 'pending')
                  .toString()
                  .toLowerCase();
              final isPending = status == 'pending';
              final stops = (trip['stops'] is List)
                  ? trip['stops'] as List
                  : [];
              final start =
                  trip['start location'] ?? trip['start_location'] ?? 'Origin';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                color: const Color(0xFF1E293B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Colors.white10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Trip ID, Status & Delete button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Trip #$tripId',
                            style: const TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isPending
                                      ? Colors.amber.withValues(alpha: 0.2)
                                      : Colors.green.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    color: isPending
                                        ? Colors.amberAccent
                                        : Colors.greenAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (isPending) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                    size: 20,
                                  ),
                                  tooltip: 'Delete Mistaken Trip',
                                  onPressed: () => _handleDeleteTrip(tripId),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Stop by Stop Route Preview
                      Text(
                        'Origin: $start',
                        style: const TextStyle(
                          color: Colors.blueAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (stops.isNotEmpty)
                        for (var stop in stops) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 12, top: 4),
                            child: Row(
                              children: [
                                Icon(
                                  stop['is_final'] == true
                                      ? Icons.location_on
                                      : Icons.arrow_right,
                                  size: 16,
                                  color: stop['is_final'] == true
                                      ? Colors.redAccent
                                      : Colors.white70,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${stop['stop_order']}. ${stop['destination_name'] ?? 'Stop'} ${stop['is_final'] == true ? '(Final Destination)' : ''}',
                                  style: TextStyle(
                                    color: stop['is_final'] == true
                                        ? Colors.white
                                        : Colors.white70,
                                    fontSize: 13,
                                    fontWeight: stop['is_final'] == true
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      const SizedBox(height: 8),
                      Text(
                        'Remarks: ${trip['remarks'] ?? 'None'}',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
