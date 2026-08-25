// lib/screens/admin/admin_trips_approval_screen.dart
import 'package:flutter/material.dart';
import '../../services/admin_service.dart';

class AdminTripsApprovalScreen extends StatefulWidget {
  final int initialTab;
  const AdminTripsApprovalScreen({super.key, this.initialTab = 0});

  @override
  State<AdminTripsApprovalScreen> createState() =>
      _AdminTripsApprovalScreenState();
}

class _AdminTripsApprovalScreenState extends State<AdminTripsApprovalScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<dynamic>> _pendingFuture;
  late Future<List<dynamic>> _approvedFuture;
  int? _processingId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _refresh();
  }

  void _refresh() {
    setState(() {
      _pendingFuture = AdminService.getAdminTrips(status: 'pending');
      _approvedFuture = AdminService.getAdminTrips(status: 'approved');
    });
  }

  // DIALOG TO SET OR EDIT TRIP AMOUNT
  Future<void> _openAmountDialog({
    required int tripId,
    required String driver,
    required double currentAmount,
    required bool isAlreadyApproved,
  }) async {
    final TextEditingController amountController = TextEditingController(
      text: currentAmount > 0 ? currentAmount.toStringAsFixed(2) : '',
    );

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.redAccent),
        ),
        title: Row(
          children: [
            const Icon(Icons.monetization_on, color: Colors.greenAccent),
            const SizedBox(width: 8),
            Text(
              isAlreadyApproved
                  ? 'Set Amount for Trip #$tripId'
                  : 'Approve & Set Amount #$tripId',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Driver: $driver',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            if (isAlreadyApproved) ...[
              const SizedBox(height: 4),
              const Text(
                'Status: Already Approved by Approver',
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Text(
              'Trip Amount (\$ / Rs.) *',
              style: TextStyle(
                color: Colors.greenAccent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                prefixText: '\$ ',
                prefixStyle: const TextStyle(
                  color: Colors.greenAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                hintText: 'e.g. 350.00',
                hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                filled: true,
                fillColor: const Color(0xFF0F172A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.shade700,
            ),
            onPressed: () {
              if (amountController.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: Text(
              isAlreadyApproved ? 'Save Amount' : 'Approve & Save',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final double amt = double.tryParse(amountController.text.trim()) ?? 0.0;
      setState(() => _processingId = tripId);
      final success = await AdminService.setTripAmount(
        tripId: tripId,
        amount: amt,
      );
      setState(() => _processingId = null);

      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Trip #$tripId amount updated to \$$amt!'),
            backgroundColor: Colors.green,
          ),
        );
        _refresh();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update trip amount.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('Admin Trip Controls'),
        backgroundColor: Colors.redAccent.shade700,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.pending_actions), text: 'Pending Trips'),
            Tab(icon: Icon(Icons.check_circle_outline), text: 'Approved Trips'),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. PENDING TAB (Admin can Approve and Set Amount)
          RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: FutureBuilder<List<dynamic>>(
              future: _pendingFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.redAccent),
                  );
                }
                final trips = snapshot.data ?? [];
                if (trips.isEmpty) {
                  return const Center(
                    child: Text(
                      'No pending driver trips.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: trips.length,
                  itemBuilder: (context, index) {
                    final trip = trips[index];
                    final int id = trip['id'];
                    final String driver = trip['user'] ?? 'Driver';
                    final String start = trip['start_location'] ?? 'Origin';
                    final List stops = trip['stops'] is List
                        ? trip['stops']
                        : [];
                    final isBusy = _processingId == id;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      color: const Color(0xFF1E293B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Colors.amber, width: 1),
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
                                  'Trip #$id (Driver: $driver)',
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
                                    'PENDING',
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
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: isBusy
                                    ? null
                                    : () => _openAmountDialog(
                                        tripId: id,
                                        driver: driver,
                                        currentAmount: 0.0,
                                        isAlreadyApproved: false,
                                      ),
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  'Approve & Set Amount',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent.shade700,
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

          // 2. APPROVED TAB (Admin can Add/Edit Amount on already approved trips)
          RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: FutureBuilder<List<dynamic>>(
              future: _approvedFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.redAccent),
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
                    final int id = trip['id'];
                    final String driver = trip['user'] ?? 'Driver';
                    final double amt =
                        double.tryParse(
                          trip['trip_amount']?.toString() ?? '0',
                        ) ??
                        0.0;
                    final bool hasAmount = amt > 0.0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      color: const Color(0xFF1E293B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: hasAmount
                              ? Colors.white12
                              : Colors.orangeAccent.withValues(alpha: 0.6),
                          width: hasAmount ? 1 : 1.5,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Trip #$id',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade900
                                              .withValues(alpha: 0.4),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: const Text(
                                          'APPROVED',
                                          style: TextStyle(
                                            color: Colors.greenAccent,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Driver: $driver',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    'Route: ${trip['start_location']}',
                                    style: const TextStyle(
                                      color: Colors.blueAccent,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    hasAmount
                                        ? 'Amount: \$${amt.toStringAsFixed(2)}'
                                        : '⚠️ Amount not yet assigned',
                                    style: TextStyle(
                                      color: hasAmount
                                          ? Colors.greenAccent
                                          : Colors.orangeAccent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _openAmountDialog(
                                tripId: id,
                                driver: driver,
                                currentAmount: amt,
                                isAlreadyApproved: true,
                              ),
                              icon: Icon(
                                hasAmount ? Icons.edit : Icons.add_circle,
                                size: 16,
                                color: Colors.white,
                              ),
                              label: Text(
                                hasAmount ? 'Edit Amount' : 'Set Amount',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: hasAmount
                                    ? Colors.blueGrey.shade700
                                    : Colors.orange.shade800,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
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
        ],
      ),
    );
  }
}
