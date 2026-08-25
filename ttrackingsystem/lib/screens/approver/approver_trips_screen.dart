// lib/screens/approver/approver_trips_screen.dart
import 'package:flutter/material.dart';
import '../../services/approver_service.dart';

class ApproverTripsScreen extends StatefulWidget {
  final int initialTabIndex;
  const ApproverTripsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<ApproverTripsScreen> createState() => _ApproverTripsScreenState();
}

class _ApproverTripsScreenState extends State<ApproverTripsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<dynamic>> _pendingFuture;
  late Future<List<dynamic>> _approvedFuture;
  int? _processingTripId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _refreshAll();
  }

  void _refreshAll() {
    setState(() {
      _pendingFuture = ApproverService.getTrips(status: 'pending');
      _approvedFuture = ApproverService.getTrips(status: 'approved');
    });
  }

  // 1-TAP DIRECT APPROVAL (NO AMOUNT PROMPT)
  Future<void> _handleDirectApprove(int tripId) async {
    setState(() => _processingTripId = tripId);

    final success = await ApproverService.approveTrip(tripId);

    setState(() => _processingTripId = null);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Trip #$tripId has been APPROVED!'),
          backgroundColor: Colors.green,
        ),
      );
      _refreshAll();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Failed to approve trip.'),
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
        title: const Text('Trip Approval Management'),
        backgroundColor: Colors.indigo,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.indigoAccent,
          tabs: const [
            Tab(icon: Icon(Icons.pending_actions), text: 'Pending Approval'),
            Tab(icon: Icon(Icons.check_circle_outline), text: 'Approved Trips'),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refreshAll),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. PENDING TAB
          RefreshIndicator(
            onRefresh: () async => _refreshAll(),
            child: FutureBuilder<List<dynamic>>(
              future: _pendingFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Colors.indigoAccent,
                    ),
                  );
                }

                final trips = snapshot.data ?? [];
                if (trips.isEmpty) {
                  return const Center(
                    child: Text(
                      'No pending driver trips awaiting approval.',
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
                    final String driver = trip['user'] ?? 'Driver';
                    final String start = trip['start_location'] ?? 'Origin';
                    final List stops = trip['stops'] is List
                        ? trip['stops']
                        : [];
                    final isBusy = _processingTripId == tripId;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      color: const Color(0xFF1E293B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Colors.amber, width: 0.8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Trip #$tripId (Driver: $driver)',
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'AWAITING REVIEW',
                                    style: TextStyle(
                                      color: Colors.amberAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Origin: $start',
                              style: const TextStyle(
                                color: Colors.blueAccent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            for (var s in stops)
                              Padding(
                                padding: const EdgeInsets.only(left: 8, top: 3),
                                child: Text(
                                  '➔ Stop ${s['stop_order']}: ${s['destination_name']}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 14),

                            // DIRECT 1-TAP APPROVE BUTTON (NO AMOUNT DIALOG)
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: isBusy
                                    ? null
                                    : () => _handleDirectApprove(tripId),
                                icon: isBusy
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.check_circle,
                                        color: Colors.white,
                                      ),
                                label: const Text(
                                  'Approve Trip',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade700,
                                ),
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
          ),

          // 2. APPROVED TAB
          FutureBuilder<List<dynamic>>(
            future: _approvedFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.indigoAccent),
                );
              }

              final trips = snapshot.data ?? [];
              if (trips.isEmpty) {
                return const Center(
                  child: Text(
                    'No approved trips archive.',
                    style: TextStyle(color: Colors.white70),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: trips.length,
                itemBuilder: (context, index) {
                  final trip = trips[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: const Color(0xFF1E293B),
                    child: ListTile(
                      title: Text(
                        'Trip #${trip['id']} - ${trip['start_location']}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Approved by: ${trip['approved_by_name'] ?? 'Approver'}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      trailing: const Icon(
                        Icons.check_circle,
                        color: Colors.greenAccent,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
