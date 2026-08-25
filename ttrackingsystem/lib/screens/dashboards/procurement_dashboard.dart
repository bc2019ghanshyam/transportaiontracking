// lib/screens/dashboards/procurement_dashboard.dart
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/procurement_service.dart';
import '../auth/login_screen.dart';
import '../procurement/export_pdf_modal.dart';

class ProcurementDashboard extends StatefulWidget {
  const ProcurementDashboard({super.key});

  @override
  State<ProcurementDashboard> createState() => _ProcurementDashboardState();
}

class _ProcurementDashboardState extends State<ProcurementDashboard> {
  late Future<Map<String, dynamic>> _dataFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _dataFuture = ProcurementService.getProcurementData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final String officerName =
        AuthService.currentUsername ?? 'Procurement Officer';

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('Procurement Hub'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export PDF Report',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const ExportPdfModal(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () {
              AuthService.logout();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadData(),
        color: Colors.tealAccent,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _dataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.teal),
              );
            }

            final summary = snapshot.data?['summary'] ?? {};
            final List trips = snapshot.data?['trips'] ?? [];

            final double today =
                double.tryParse(summary['today_spend']?.toString() ?? '0') ??
                0.0;
            final double week =
                double.tryParse(summary['week_spend']?.toString() ?? '0') ??
                0.0;
            final double month =
                double.tryParse(summary['month_spend']?.toString() ?? '0') ??
                0.0;
            final double total =
                double.tryParse(summary['total_spend']?.toString() ?? '0') ??
                0.0;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. WELCOME HEADER
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.teal, Color(0xFF0D9488)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.inventory_2,
                            size: 30,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Procurement & Financials',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                officerName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 2. FINANCIAL STATS CARDS
                  const Text(
                    'Expenditure Overview',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      _StatBox(
                        title: 'Today',
                        amount: today,
                        color: Colors.blueAccent,
                      ),
                      const SizedBox(width: 8),
                      _StatBox(
                        title: 'This Week',
                        amount: week,
                        color: Colors.amberAccent,
                      ),
                      const SizedBox(width: 8),
                      _StatBox(
                        title: 'This Month',
                        amount: month,
                        color: Colors.greenAccent,
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Total All-Time Spend Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.tealAccent.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.account_balance_wallet,
                              color: Colors.tealAccent,
                              size: 22,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'All-Time Total Spend:',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '\$${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.tealAccent,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 3. RECENT TRIP RECORDS
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Trip Records (${trips.length})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => const ExportPdfModal(),
                          );
                        },
                        icon: const Icon(
                          Icons.picture_as_pdf,
                          color: Colors.tealAccent,
                          size: 16,
                        ),
                        label: const Text(
                          'Export PDF',
                          style: TextStyle(
                            color: Colors.tealAccent,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (trips.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      alignment: Alignment.center,
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 54,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No Trip Records Found',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Create a trip in Driver mode to see it here.',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: trips.length,
                      itemBuilder: (context, index) {
                        final trip = trips[index];
                        final int id = trip['id'] ?? (index + 1);
                        final String driver = (trip['user'] ?? 'Driver')
                            .toString();
                        final String start =
                            (trip['start_location'] ?? 'Origin').toString();
                        final String status = (trip['status'] ?? 'pending')
                            .toString()
                            .toUpperCase();
                        final double amt =
                            double.tryParse(
                              trip['trip_amount']?.toString() ?? '0',
                            ) ??
                            0.00;
                        final List stops = trip['stops'] is List
                            ? trip['stops']
                            : [];

                        final bool isApproved = status == 'APPROVED';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          color: const Color(0xFF1E293B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: Colors.white10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Trip #$id',
                                            style: const TextStyle(
                                              color: Colors.tealAccent,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isApproved
                                                  ? Colors.green.shade900
                                                        .withValues(alpha: 0.4)
                                                  : Colors.amber.shade900
                                                        .withValues(alpha: 0.4),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              status,
                                              style: TextStyle(
                                                color: isApproved
                                                    ? Colors.greenAccent
                                                    : Colors.amberAccent,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Driver: $driver',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        'Origin: $start',
                                        style: const TextStyle(
                                          color: Colors.blueAccent,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      for (var s in stops)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            left: 6,
                                            top: 2,
                                          ),
                                          child: Text(
                                            '➔ ${s['destination_name'] ?? 'Stop'}',
                                            style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '\$${amt.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Colors.greenAccent,
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      trip['created_at']
                                              ?.toString()
                                              .split('T')
                                              .first ??
                                          '',
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;

  const _StatBox({
    required this.title,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
            ),
            const SizedBox(height: 6),
            Text(
              '\$${amount.toStringAsFixed(0)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
